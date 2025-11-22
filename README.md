# Legal Search Engine - AI-Powered Legal Research Platform

A comprehensive full-stack application featuring AI-powered semantic search, document analysis, and intelligent legal research capabilities.

## ✨ Key Features

- **🔍 Semantic Search**: Advanced AI-powered search using natural language queries
- **🤖 AI Analysis**: Document summarization, judgment analysis, and precedent finding
- **📊 Dashboard**: Real-time statistics and activity monitoring
- **👥 User Management**: Authentication, authorization, and role-based access
- **🎨 Modern UI**: Responsive React frontend with TailwindCSS and intuitive design
- **🐳 Docker Ready**: Complete containerization with deployment scripts
- **📱 Service Health**: Real-time service monitoring and status indicators

## 🏗️ Architecture

- **Frontend**: React 18, TailwindCSS, Axios, React Router
- **Backend**: Node.js, Express, MongoDB, Mongoose, JWT Authentication
- **AI Service**: Python, Flask, Sentence Transformers, OpenAI GPT-3.5-turbo
- **Database**: MongoDB with vector search capabilities
- **Deployment**: Docker, Docker Compose, Nginx reverse proxy

## 🚀 Quick Start (Docker)

### Prerequisites
- Docker Desktop (Windows/Mac) or Docker + Docker Compose (Linux)
- OpenAI API Key

### One-Command Deployment
```bash
# Clone and deploy
git clone <repository-url>
cd legal-search-engine
./scripts/deploy.sh
```

Access the application at:
- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:5000/api
- **AI Service**: http://localhost:5001

## 📋 Manual Setup

### 1. Backend Configuration
```bash
cd backend
npm install

# Create .env file
cp .env.example .env
# Edit .env with your MongoDB URI and JWT secret
npm start
```

### 2. AI Service Setup
```bash
cd ai-service
pip install -r requirements.txt

# Create .env file
cp .env.example .env
# Add your OpenAI API key: OPENAI_API_KEY=sk-your-key-here
python app_improved.py
```

### 3. Frontend Setup
```bash
cd frontend
npm install

# Create .env file
cp .env.example .env
npm start
```

## 🔧 Configuration Files

### Backend (.env)
```env
PORT=5000
NODE_ENV=development
MONGODB_URI=mongodb://localhost:27017/legal-search
JWT_SECRET=your_jwt_secret_key_here_change_this_in_production
PYTHON_AI_SERVICE_URL=http://localhost:5001
CORS_ORIGIN=http://localhost:3000
```

### AI Service (.env)
```env
MONGODB_URI=mongodb://localhost:27017/legal-search
OPENAI_API_KEY=sk-your_openai_api_key_here
PORT=5001
FLASK_ENV=development
EMBEDDING_MODEL=all-MiniLM-L6-v2
```

### Frontend (.env)
```env
REACT_APP_API_URL=http://localhost:5000/api
REACT_APP_AI_SERVICE_URL=http://localhost:5001
REACT_APP_GOOGLE_ANALYTICS_ID=
```

## 📁 Project Structure

```
legal-search-engine/
├── backend/                    # Node.js/Express API
│   ├── controllers/           # Route controllers
│   ├── middleware/            # Custom middleware
│   ├── models/                # MongoDB models
│   ├── routes/                # API routes
│   ├── .env                   # Environment variables
│   └── server.js              # Main server file
├── ai-service/                # Python AI Service
│   ├── app_improved.py        # Improved Flask application
│   ├── config.py              # Configuration management
│   ├── utils.py               # Utility functions
│   ├── requirements.txt       # Python dependencies
│   └── .env.example           # Environment template
├── frontend/                   # React Frontend
│   ├── src/
│   │   ├── components/        # Reusable components
│   │   │   ├── AIFeatures.jsx # AI-powered features
│   │   │   └── ServiceStatus.jsx # Service monitoring
│   │   ├── pages/             # Page components
│   │   │   └── Dashboard.jsx  # Main dashboard
│   │   ├── services/          # API service clients
│   │   └── App.js             # Main application
│   └── package.json
├── scripts/                   # Deployment and utility scripts
│   ├── deploy.sh              # Bash deployment script
│   ├── deploy.ps1             # PowerShell deployment script
│   └── init-mongo.js          # MongoDB initialization
├── docker-compose.yml         # Multi-service orchestration
├── Dockerfile                 # Multi-stage build configuration
├── .dockerignore              # Docker build exclusions
├── DEPLOYMENT.md              # Comprehensive deployment guide
└── README.md                  # This file
```

## 🌐 API Endpoints

### Authentication
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - User login
- `GET /api/auth/user` - Get current user profile

### Cases Management
- `GET /api/cases` - List all cases
- `GET /api/cases/search?q={query}` - Search cases
- `GET /api/cases/:id` - Get case by ID
- `POST /api/cases` - Create new case (admin)
- `PUT /api/cases/:id` - Update case (admin)
- `DELETE /api/cases/:id` - Delete case (admin)

### AI Service Endpoints
- `GET /health` - Service health check
- `POST /search` - Semantic search with AI
- `POST /summarize` - Generate document summary
- `POST /analyze-judgment` - Analyze legal judgment
- `POST /find-precedents` - Find relevant precedents
- `POST /compare-cases` - Compare multiple cases

## 🐳 Docker Deployment

### Development Mode
```bash
# Start all services
docker-compose up -d --build

# View logs
docker-compose logs -f
```

### Production Mode
```bash
# Deploy with nginx reverse proxy
docker-compose --profile production up -d --build
```

### Service Management
```bash
# Check service status
docker-compose ps

# Restart specific service
docker-compose restart backend

# Access service container
docker-compose exec backend bash
```

## 🔍 AI Features

### Semantic Search
- Natural language query processing
- Vector similarity matching
- Relevance scoring and ranking

### Document Analysis
- Automatic text summarization
- Legal judgment analysis
- Key issue extraction
- Precedent identification

### Case Comparison
- Multi-case similarity analysis
- Legal principle extraction
- Outcome prediction insights

## 📊 Monitoring & Health

### Service Status Dashboard
- Real-time service health monitoring
- API response time tracking
- Error rate monitoring
- Resource usage statistics

### Health Checks
```bash
# Backend health
curl http://localhost:5000/api/health

# AI service health
curl http://localhost:5001/health

# Database connectivity
docker-compose exec mongodb mongosh --eval "db.adminCommand('ping')"
```

## 🛠️ Development

### Running Tests
```bash
# Backend tests
cd backend && npm test

# Frontend tests
cd frontend && npm test

# AI service tests
cd ai-service && python -m pytest
```

### Code Quality
```bash
# Backend linting
cd backend && npm run lint

# Frontend linting
cd frontend && npm run lint

# Python linting
cd ai-service && flake8 .
```

## 🔒 Security

### Authentication
- JWT-based authentication
- Role-based access control
- Secure password hashing
- API rate limiting

### Data Protection
- Environment variable encryption
- CORS configuration
- Input validation and sanitization
- SQL injection prevention

## 📈 Performance

### Optimization Features
- In-memory embedding cache
- Database query optimization
- API response caching
- Lazy loading components

### Monitoring
- Response time tracking
- Error rate monitoring
- Resource usage metrics
- User activity analytics

## 🚀 Production Deployment

### Cloud Deployment
See [DEPLOYMENT.md](./DEPLOYMENT.md) for comprehensive deployment instructions including:
- AWS/GCP/Azure deployment
- SSL certificate configuration
- Load balancing setup
- Backup strategies
- Monitoring and alerting

### Environment Variables
```env
NODE_ENV=production
DEBUG=false
LOG_LEVEL=info
CORS_ORIGIN=https://yourdomain.com
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

- 📖 Check the [DEPLOYMENT.md](./DEPLOYMENT.md) for deployment issues
- 🔍 Review service logs for debugging
- 📧 Create an issue for bug reports
- 🎉 Join our community for discussions

---

**🎯 Ready to revolutionize legal research with AI?** Deploy now and experience the future of legal search!
