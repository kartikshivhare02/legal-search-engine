from flask import Flask, request, jsonify
from flask_cors import CORS
from sentence_transformers import SentenceTransformer, util
import torch
import os
from dotenv import load_dotenv
from pymongo import MongoClient
import openai
import time
import json
from typing import List, Dict, Any, Optional

# Load environment variables
load_dotenv()

app = Flask(__name__)
CORS(app)

# Initialize models
print("Loading sentence transformer model...")
model = SentenceTransformer('all-MiniLM-L6-v2')
print("Model loaded successfully!")

# MongoDB connection
mongo_uri = os.getenv('MONGODB_URI', 'mongodb://localhost:27017/legal-search')
client = MongoClient(mongo_uri)
db = client.get_database()

# OpenAI API Key
openai.api_key = os.getenv('OPENAI_API_KEY')

# Cache for embeddings to improve performance
embedding_cache = {}

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({"status": "healthy", "model": "sentence-transformers/all-MiniLM-L6-v2"})

@app.route('/search', methods=['POST'])
def search():
    try:
        data = request.json
        query = data.get('query', '')
        limit = int(data.get('limit', 5))
        
        if not query:
            return jsonify({"error": "Query is required"}), 400
            
        # Get query embedding
        if query in embedding_cache:
            query_embedding = embedding_cache[query]
        else:
            query_embedding = model.encode(query, convert_to_tensor=True)
            embedding_cache[query] = query_embedding
        
        # Get all cases from database
        cases = list(db.cases.find({}, {
            'case_title': 1,
            'summary': 1,
            'sections': 1,
            'tags': 1,
            'year': 1,
            'court': 1
        }))
        
        # Calculate similarity scores
        results = []
        for case in cases:
            # Get or create document embedding
            doc_key = str(case['_id'])
            if doc_key in embedding_cache:
                doc_embedding = embedding_cache[doc_key]
            else:
                # Combine relevant fields for embedding
                doc_text = f"{case['case_title']} {case['summary']} {' '.join(case.get('tags', []))}"
                doc_embedding = model.encode(doc_text, convert_to_tensor=True)
                embedding_cache[doc_key] = doc_embedding
            
            # Calculate similarity
            similarity = util.pytorch_cos_sim(query_embedding, doc_embedding).item()
            
            results.append({
                'id': str(case['_id']),
                'case_title': case['case_title'],
                'summary': case['summary'],
                'sections': case.get('sections', []),
                'tags': case.get('tags', []),
                'year': case.get('year'),
                'court': case.get('court', ''),
                'score': similarity
            })
        
        # Sort by similarity score (descending)
        results.sort(key=lambda x: x['score'], reverse=True)
        
        # Get top N results
        top_results = results[:limit]
        
        return jsonify({
            'query': query,
            'results': top_results,
            'total_results': len(results)
        })
        
    except Exception as e:
        print(f"Error in search: {str(e)}")
        return jsonify({"error": str(e)}), 500

@app.route('/summarize', methods=['POST'])
def summarize():
    try:
        data = request.json
        text = data.get('text', '')
        
        if not text:
            return jsonify({"error": "Text is required for summarization"}), 400
        
        # Use OpenAI for summarization
        response = openai.ChatCompletion.create(
            model="gpt-3.5-turbo",
            messages=[
                {"role": "system", "content": "You are a legal expert. Provide a concise 3-5 sentence summary of the following legal judgment, focusing on key facts, legal issues, and the court's decision."},
                {"role": "user", "content": text[:8000]}  # Limit text length to avoid token limits
            ],
            max_tokens=200,
            temperature=0.3
        )
        
        summary = response.choices[0].message.content.strip()
        
        return jsonify({
            'original_length': len(text),
            'summary': summary
        })
        
    except Exception as e:
        print(f"Error in summarization: {str(e)}")
        return jsonify({"error": str(e)}), 500

@app.route('/analyze-judgment', methods=['POST'])
def analyze_judgment():
    try:
        data = request.json
        judgment_text = data.get('text', '')
        
        if not judgment_text:
            return jsonify({"error": "Judgment text is required"}), 400
        
        # Analyze the judgment using OpenAI
        response = openai.ChatCompletion.create(
            model="gpt-3.5-turbo",
            messages=[
                {
                    "role": "system",
                    "content": """You are an expert legal analyst. Analyze the provided judgment text and extract the following:
                    1. Key legal issues
                    2. Applicable laws and precedents
                    3. Court's decision and reasoning
                    4. Potential impact on future cases
                    
                    Return the analysis in JSON format with these keys: legal_issues, applicable_laws, decision_summary, impact_analysis"""
                },
                {"role": "user", "content": judgment_text[:12000]}
            ],
            max_tokens=800,
            temperature=0.3
        )
        
        analysis = response.choices[0].message.content.strip()
        
        # Try to parse the JSON response
        try:
            analysis_json = json.loads(analysis)
            return jsonify(analysis_json)
        except json.JSONDecodeError:
            # If JSON parsing fails, return as text
            return jsonify({"analysis": analysis})
            
    except Exception as e:
        print(f"Error in judgment analysis: {str(e)}")
        return jsonify({"error": str(e)}), 500

@app.route('/find-precedents', methods=['POST'])
def find_precedents():
    try:
        data = request.json
        query = data.get('query', '')
        jurisdiction = data.get('jurisdiction', '')
        limit = int(data.get('limit', 5))
        
        if not query:
            return jsonify({"error": "Query is required"}), 400
            
        # First, find similar cases using semantic search
        search_results = db.cases.aggregate([
            {
                "$vectorSearch": {
                    "index": "case_embeddings",
                    "path": "embedding",
                    "queryVector": model.encode(query).tolist(),
                    "numCandidates": 100,
                    "limit": limit * 2  # Get more results to filter by jurisdiction
                }
            },
            {"$match": {"jurisdiction": jurisdiction}} if jurisdiction else {"$match": {}},
            {"$limit": limit},
            {
                "$project": {
                    "_id": 1,
                    "case_title": 1,
                    "year": 1,
                    "court": 1,
                    "summary": 1,
                    "score": {"$meta": "vectorSearchScore"}
                }
            }
        ])
        
        precedents = list(search_results)
        
        # Add AI-powered analysis of how each precedent relates to the query
        for precedent in precedents:
            precedent['relevance_analysis'] = analyze_precedent_relevance(query, precedent)
            
        return jsonify({
            "query": query,
            "jurisdiction": jurisdiction,
            "precedents": precedents
        })
        
    except Exception as e:
        print(f"Error in finding precedents: {str(e)}")
        return jsonify({"error": str(e)}), 500

def analyze_precedent_relevance(query: str, precedent: Dict[str, Any]) -> str:
    """Generate an AI analysis of how a precedent relates to the query."""
    try:
        response = openai.ChatCompletion.create(
            model="gpt-3.5-turbo",
            messages=[
                {
                    "role": "system",
                    "content": """You are a legal expert. Analyze how the given legal precedent is relevant to the provided legal query. 
                    Focus on the legal principles, reasoning, and potential application to the query. Keep the analysis concise."""
                },
                {
                    "role": "user",
                    "content": f"""Legal Query: {query}
                    
                    Precedent: {precedent.get('case_title', 'Unknown')} ({precedent.get('year', 'N/A')})
                    Summary: {precedent.get('summary', 'No summary available')}
                    
                    How is this precedent relevant to the query?"""
                }
            ],
            max_tokens=300,
            temperature=0.3
        )
        
        return response.choices[0].message.content.strip()
        
    except Exception as e:
        print(f"Error in analyzing precedent relevance: {str(e)}")
        return "Relevance analysis not available."

@app.route('/compare-cases', methods=['POST'])
def compare_cases():
    try:
        data = request.json
        case1_id = data.get('case1_id')
        case2_id = data.get('case2_id')
        
        if not case1_id or not case2_id:
            return jsonify({"error": "Both case1_id and case2_id are required"}), 400
            
        # Fetch both cases
        case1 = db.cases.find_one({"_id": case1_id}, {"case_title": 1, "summary": 1, "judgment_text": 1, "year": 1, "court": 1})
        case2 = db.cases.find_one({"_id": case2_id}, {"case_title": 1, "summary": 1, "judgment_text": 1, "year": 1, "court": 1})
        
        if not case1 or not case2:
            return jsonify({"error": "One or both cases not found"}), 404
            
        # Generate comparison using AI
        response = openai.ChatCompletion.create(
            model="gpt-3.5-turbo",
            messages=[
                {
                    "role": "system",
                    "content": """You are a legal expert. Compare the two provided legal cases, focusing on:
                    1. Similarities in legal issues and facts
                    2. Differences in court decisions and reasoning
                    3. How the cases might influence each other
                    4. The evolution of legal principles between the cases
                    
                    Provide a structured comparison with clear headings."""
                },
                {
                    "role": "user",
                    "content": f"""Case 1: {case1.get('case_title', 'Unknown')} ({case1.get('year', 'N/A')}, {case1.get('court', 'Unknown court')})
                    Summary: {case1.get('summary', 'No summary available')}
                    
                    Case 2: {case2.get('case_title', 'Unknown')} ({case2.get('year', 'N/A')}, {case2.get('court', 'Unknown court')})
                    Summary: {case2.get('summary', 'No summary available')}
                    
                    Please provide a detailed comparison of these two cases."""
                }
            ],
            max_tokens=1000,
            temperature=0.3
        )
        
        comparison = response.choices[0].message.content.strip()
        
        return jsonify({
            "case1": {"title": case1.get('case_title'), "year": case1.get('year'), "court": case1.get('court')},
            "case2": {"title": case2.get('case_title'), "year": case2.get('year'), "court": case2.get('court')},
            "comparison": comparison
        })
        
    except Exception as e:
        print(f"Error in comparing cases: {str(e)}")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    port = int(os.getenv('PORT', 5001))
    app.run(host='0.0.0.0', port=port, debug=True)
