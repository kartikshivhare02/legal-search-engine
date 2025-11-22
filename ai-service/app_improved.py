from flask import Flask, request, jsonify
from flask_cors import CORS
from sentence_transformers import SentenceTransformer, util
import torch
import os
import openai
import time
import json
from typing import List, Dict, Any, Optional
from pymongo import MongoClient
from config import Config
from utils import rate_limit, handle_openai_error, validate_json_payload, embedding_cache, logger

# Initialize Flask app
app = Flask(__name__)

# Configure CORS
CORS(app, origins=Config.CORS_ORIGINS)

# Validate configuration
try:
    Config.validate()
    logger.info("Configuration validated successfully")
except ValueError as e:
    logger.error(f"Configuration validation failed: {e}")
    print(f"ERROR: {e}")
    print("Please set up your environment variables correctly. See .env.example for reference.")
    exit(1)

# Initialize models
logger.info("Loading sentence transformer model...")
try:
    model = SentenceTransformer(Config.SENTENCE_TRANSFORMER_MODEL)
    logger.info(f"Model {Config.SENTENCE_TRANSFORMER_MODEL} loaded successfully!")
except Exception as e:
    logger.error(f"Failed to load model: {e}")
    print(f"ERROR: Could not load sentence transformer model: {e}")
    exit(1)

# MongoDB connection
try:
    client = MongoClient(Config.MONGODB_URI)
    db = client[Config.MONGODB_DB_NAME]
    # Test connection
    client.admin.command('ping')
    logger.info("Connected to MongoDB successfully")
except Exception as e:
    logger.error(f"MongoDB connection failed: {e}")
    print(f"WARNING: Could not connect to MongoDB: {e}")
    print("Some features may not work without MongoDB.")

# OpenAI configuration
openai.api_key = Config.OPENAI_API_KEY

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy",
        "model": Config.SENTENCE_TRANSFORMER_MODEL,
        "openai_configured": bool(Config.OPENAI_API_KEY),
        "mongodb_connected": 'db' in globals(),
        "timestamp": time.time()
    })

@app.route('/search', methods=['POST'])
@rate_limit(Config.RATE_LIMIT_PER_MINUTE)
@validate_json_payload(['query'])
@handle_openai_error
def search():
    """Semantic search endpoint"""
    try:
        data = request.json
        query = data.get('query', '').strip()
        limit = min(int(data.get('limit', 5)), 20)  # Cap at 20 results
        
        if not query:
            return jsonify({"error": "Query cannot be empty"}), 400
        
        # Get query embedding (with caching)
        query_embedding = embedding_cache.get(query)
        if query_embedding is None:
            query_embedding = model.encode(query, convert_to_tensor=True)
            embedding_cache.set(query, query_embedding.tolist())
        
        # If MongoDB is available, use vector search
        if 'db' in globals():
            try:
                search_results = db.cases.aggregate([
                    {
                        "$vectorSearch": {
                            "index": "case_embeddings",
                            "path": "embedding",
                            "queryVector": query_embedding.tolist(),
                            "numCandidates": 100,
                            "limit": limit
                        }
                    },
                    {
                        "$project": {
                            "_id": 1,
                            "case_title": 1,
                            "year": 1,
                            "court": 1,
                            "summary": 1,
                            "jurisdiction": 1,
                            "score": {"$meta": "vectorSearchScore"}
                        }
                    }
                ])
                
                results = list(search_results)
                
                # Add AI-powered relevance analysis if OpenAI is configured
                if Config.OPENAI_API_KEY and len(results) > 0:
                    for result in results:
                        result['relevance_analysis'] = generate_relevance_analysis(query, result)
                
                return jsonify({
                    "query": query,
                    "results": results,
                    "total": len(results),
                    "method": "vector_search"
                })
                
            except Exception as e:
                logger.warning(f"Vector search failed, falling back to mock results: {e}")
        
        # Fallback: Mock results for demonstration
        mock_results = generate_mock_results(query, limit)
        return jsonify({
            "query": query,
            "results": mock_results,
            "total": len(mock_results),
            "method": "mock",
            "note": "Using mock results. Configure MongoDB for real search."
        })
        
    except Exception as e:
        logger.error(f"Search error: {e}")
        return jsonify({"error": "Search failed"}), 500

@app.route('/summarize', methods=['POST'])
@rate_limit(Config.RATE_LIMIT_PER_MINUTE)
@validate_json_payload(['text'])
@handle_openai_error
def summarize():
    """Text summarization endpoint"""
    try:
        data = request.json
        text = data.get('text', '').strip()
        
        if not text:
            return jsonify({"error": "Text cannot be empty"}), 400
        
        if len(text) > 10000:
            return jsonify({"error": "Text too long (max 10000 characters)"}), 400
        
        if not Config.OPENAI_API_KEY:
            return jsonify({"error": "OpenAI API key not configured"}), 500
        
        response = openai.ChatCompletion.create(
            model=Config.OPENAI_MODEL,
            messages=[
                {
                    "role": "system",
                    "content": "You are a legal expert. Summarize the following legal text concisely, preserving key legal points and decisions."
                },
                {"role": "user", "content": text}
            ],
            max_tokens=min(Config.OPENAI_MAX_TOKENS, 500),
            temperature=Config.OPENAI_TEMPERATURE
        )
        
        summary = response.choices[0].message.content.strip()
        
        return jsonify({
            "original_length": len(text),
            "summary": summary,
            "summary_length": len(summary),
            "compression_ratio": round(len(summary) / len(text), 2)
        })
        
    except Exception as e:
        logger.error(f"Summarization error: {e}")
        return jsonify({"error": "Summarization failed"}), 500

@app.route('/analyze-judgment', methods=['POST'])
@rate_limit(Config.RATE_LIMIT_PER_MINUTE)
@validate_json_payload(['text'])
@handle_openai_error
def analyze_judgment():
    """Legal judgment analysis endpoint"""
    try:
        data = request.json
        judgment_text = data.get('text', '').strip()
        
        if not judgment_text:
            return jsonify({"error": "Judgment text cannot be empty"}), 400
        
        if len(judgment_text) > 15000:
            return jsonify({"error": "Text too long (max 15000 characters)"}), 400
        
        if not Config.OPENAI_API_KEY:
            return jsonify({"error": "OpenAI API key not configured"}), 500
        
        response = openai.ChatCompletion.create(
            model=Config.OPENAI_MODEL,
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
            max_tokens=min(Config.OPENAI_MAX_TOKENS, 800),
            temperature=Config.OPENAI_TEMPERATURE
        )
        
        analysis = response.choices[0].message.content.strip()
        
        # Try to parse the JSON response
        try:
            analysis_json = json.loads(analysis)
            return jsonify(analysis_json)
        except json.JSONDecodeError:
            # If JSON parsing fails, return as text
            return jsonify({"analysis": analysis, "format": "text"})
            
    except Exception as e:
        logger.error(f"Judgment analysis error: {e}")
        return jsonify({"error": "Judgment analysis failed"}), 500

@app.route('/find-precedents', methods=['POST'])
@rate_limit(Config.RATE_LIMIT_PER_MINUTE)
@validate_json_payload(['query'])
@handle_openai_error
def find_precedents():
    """Find legal precedents endpoint"""
    try:
        data = request.json
        query = data.get('query', '').strip()
        jurisdiction = data.get('jurisdiction', '').strip()
        limit = min(int(data.get('limit', 5)), 10)
        
        if not query:
            return jsonify({"error": "Query cannot be empty"}), 400
        
        # For now, return mock precedents
        precedents = generate_mock_precedents(query, jurisdiction, limit)
        
        # Add AI relevance analysis if OpenAI is configured
        if Config.OPENAI_API_KEY:
            for precedent in precedents:
                precedent['relevance_analysis'] = generate_relevance_analysis(query, precedent)
        
        return jsonify({
            "query": query,
            "jurisdiction": jurisdiction,
            "precedents": precedents,
            "total": len(precedents)
        })
        
    except Exception as e:
        logger.error(f"Precedent search error: {e}")
        return jsonify({"error": "Precedent search failed"}), 500

@app.route('/compare-cases', methods=['POST'])
@rate_limit(Config.RATE_LIMIT_PER_MINUTE)
@validate_json_payload(['case1_id', 'case2_id'])
@handle_openai_error
def compare_cases():
    """Compare legal cases endpoint"""
    try:
        data = request.json
        case1_id = data.get('case1_id')
        case2_id = data.get('case2_id')
        
        if not case1_id or not case2_id:
            return jsonify({"error": "Both case1_id and case2_id are required"}), 400
        
        if not Config.OPENAI_API_KEY:
            return jsonify({"error": "OpenAI API key not configured"}), 500
        
        # For now, generate mock comparison
        comparison = generate_mock_comparison(case1_id, case2_id)
        
        return jsonify(comparison)
        
    except Exception as e:
        logger.error(f"Case comparison error: {e}")
        return jsonify({"error": "Case comparison failed"}), 500

# Helper functions
def generate_relevance_analysis(query: str, document: Dict[str, Any]) -> str:
    """Generate AI analysis of document relevance"""
    try:
        response = openai.ChatCompletion.create(
            model=Config.OPENAI_MODEL,
            messages=[
                {
                    "role": "system",
                    "content": """You are a legal expert. Analyze how the given legal document is relevant to the provided query. 
                    Focus on the legal principles, reasoning, and potential application. Keep the analysis concise (under 150 words)."""
                },
                {
                    "role": "user",
                    "content": f"""Legal Query: {query}
                    
                    Document: {document.get('case_title', 'Unknown')} ({document.get('year', 'N/A')})
                    Summary: {document.get('summary', 'No summary available')}
                    
                    How is this document relevant to the query?"""
                }
            ],
            max_tokens=200,
            temperature=Config.OPENAI_TEMPERATURE
        )
        
        return response.choices[0].message.content.strip()
        
    except Exception as e:
        logger.error(f"Relevance analysis error: {e}")
        return "Relevance analysis not available."

def generate_mock_results(query: str, limit: int) -> List[Dict[str, Any]]:
    """Generate mock search results for demonstration"""
    mock_results = [
        {
            "_id": f"mock_1",
            "case_title": f"Mock Case involving {query}",
            "year": 2023,
            "court": "Supreme Court",
            "summary": f"This case deals with legal issues related to {query}. The court ruled in favor of the plaintiff.",
            "jurisdiction": "US",
            "score": 0.95
        },
        {
            "_id": f"mock_2", 
            "case_title": f"Similar Case on {query}",
            "year": 2022,
            "court": "Court of Appeals",
            "summary": f"A precedent-setting case that addresses {query} from a different perspective.",
            "jurisdiction": "US",
            "score": 0.87
        }
    ]
    
    return mock_results[:limit]

def generate_mock_precedents(query: str, jurisdiction: str, limit: int) -> List[Dict[str, Any]]:
    """Generate mock precedents for demonstration"""
    precedents = [
        {
            "_id": f"precedent_1",
            "case_title": f"Landmark Precedent on {query}",
            "year": 2020,
            "court": "Supreme Court",
            "summary": f"This established case set the precedent for {query} cases.",
            "jurisdiction": jurisdiction or "US",
            "score": 0.92
        }
    ]
    
    return precedents[:limit]

def generate_mock_comparison(case1_id: str, case2_id: str) -> Dict[str, Any]:
    """Generate mock case comparison"""
    return {
        "case1": {
            "title": f"Case {case1_id}",
            "year": 2023,
            "court": "Supreme Court"
        },
        "case2": {
            "title": f"Case {case2_id}",
            "year": 2022,
            "court": "Court of Appeals"
        },
        "comparison": f"Both cases address similar legal principles but reach different conclusions based on their specific facts and jurisdiction.",
        "similarities": ["Both involve contract law", "Similar legal questions"],
        "differences": ["Different jurisdictions", "Different outcomes"]
    }

if __name__ == '__main__':
    logger.info(f"Starting AI Service on port {Config.PORT}")
    logger.info(f"Environment: {Config.FLASK_ENV}")
    logger.info(f"CORS origins: {Config.CORS_ORIGINS}")
    
    app.run(
        host='0.0.0.0', 
        port=Config.PORT, 
        debug=Config.DEBUG
    )
