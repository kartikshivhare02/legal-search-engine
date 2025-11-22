import logging
import time
import hashlib
from functools import wraps
from typing import Dict, Any, Optional
import openai

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class EmbeddingCache:
    """Simple in-memory cache for embeddings"""
    
    def __init__(self):
        self.cache = {}
        self.max_size = 1000
    
    def get(self, text: str) -> Optional[list]:
        """Get cached embedding"""
        key = self._get_key(text)
        return self.cache.get(key)
    
    def set(self, text: str, embedding: list):
        """Set cached embedding"""
        key = self._get_key(text)
        if len(self.cache) >= self.max_size:
            # Remove oldest entry (simple LRU)
            oldest_key = next(iter(self.cache))
            del self.cache[oldest_key]
        self.cache[key] = embedding
    
    def _get_key(self, text: str) -> str:
        """Generate cache key for text"""
        return hashlib.md5(text.encode()).hexdigest()

def rate_limit(max_calls_per_minute: int = 60):
    """Rate limiting decorator"""
    calls = {}
    
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            # Simple rate limiting based on IP (would be better with Redis in production)
            client_ip = "127.0.0.1"  # Placeholder - would get from request
            now = time.time()
            minute_ago = now - 60
            
            # Clean old calls
            if client_ip in calls:
                calls[client_ip] = [call_time for call_time in calls[client_ip] if call_time > minute_ago]
            else:
                calls[client_ip] = []
            
            # Check rate limit
            if len(calls[client_ip]) >= max_calls_per_minute:
                return {"error": "Rate limit exceeded"}, 429
            
            # Record this call
            calls[client_ip].append(now)
            
            return func(*args, **kwargs)
        return wrapper
    return decorator

def handle_openai_error(func):
    """Decorator to handle OpenAI API errors gracefully"""
    @wraps(func)
    def wrapper(*args, **kwargs):
        try:
            return func(*args, **kwargs)
        except openai.error.RateLimitError:
            logger.error("OpenAI rate limit exceeded")
            return {"error": "AI service rate limit exceeded. Please try again later."}, 429
        except openai.error.AuthenticationError:
            logger.error("OpenAI authentication failed")
            return {"error": "AI service authentication failed. Check API key."}, 500
        except openai.error.APIError as e:
            logger.error(f"OpenAI API error: {e}")
            return {"error": "AI service temporarily unavailable."}, 503
        except Exception as e:
            logger.error(f"Unexpected error in AI service: {e}")
            return {"error": "An unexpected error occurred."}, 500
    return wrapper

def validate_json_payload(required_fields: list):
    """Decorator to validate JSON payload"""
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            from flask import request
            
            if not request.is_json:
                return {"error": "Content-Type must be application/json"}, 400
            
            data = request.get_json()
            if not data:
                return {"error": "No JSON data provided"}, 400
            
            missing_fields = [field for field in required_fields if field not in data]
            if missing_fields:
                return {"error": f"Missing required fields: {', '.join(missing_fields)}"}, 400
            
            return func(*args, **kwargs)
        return wrapper
    return decorator

# Global cache instance
embedding_cache = EmbeddingCache()
