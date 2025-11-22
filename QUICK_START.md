# 🚀 Quick Start Guide

Get your Legal Search Engine running in minutes with this step-by-step guide.

## ⚡ One-Command Deployment (Recommended)

### Prerequisites
- Docker Desktop installed
- OpenAI API key

### Deploy Now
```bash
# 1. Clone the repository
git clone <repository-url>
cd legal-search-engine

# 2. Run the deployment script
./scripts/deploy.sh

# 3. Access your application
# Frontend: http://localhost:3000
# Backend: http://localhost:5000/api
# AI Service: http://localhost:5001
```

## 🔧 Manual Quick Setup

### Step 1: Get Your OpenAI API Key
1. Visit [OpenAI Platform](https://platform.openai.com/api-keys)
2. Create a new API key
3. Copy the key (starts with `sk-`)

### Step 2: Configure Environment Files

```bash
# Backend configuration
cd backend
cp .env.example .env
# Edit .env and set your JWT_SECRET

# AI Service configuration  
cd ../ai-service
cp .env.example .env
# Edit .env and set: OPENAI_API_KEY=sk-your-actual-key-here

# Frontend configuration
cd ../frontend
cp .env.example .env
# Keep default values for local development
```

### Step 3: Start Services

#### Option A: Docker (Easiest)
```bash
# From project root
docker-compose up -d --build
```

#### Option B: Manual Start
```bash
# Terminal 1: Start MongoDB
docker run -d -p 27017:27017 --name mongodb mongo:latest

# Terminal 2: Start Backend
cd backend
npm install
npm start

# Terminal 3: Start AI Service
cd ai-service
pip install -r requirements.txt
python app_improved.py

# Terminal 4: Start Frontend
cd frontend
npm install
npm start
```

### Step 4: Verify Installation

Open your browser and test:
- **Frontend**: http://localhost:3000
- **Backend Health**: http://localhost:5000/api/health
- **AI Service Health**: http://localhost:5001/health

## 🎯 First Steps After Installation

1. **Create an Account**: Register as a new user
2. **Try Semantic Search**: Search for "contract dispute 2023"
3. **Test AI Features**: Use the AI Analysis panel
4. **Check Service Status**: View the service health dashboard

## 🆘 Common Issues & Solutions

### Problem: AI Service Not Working
**Solution**: Check your OpenAI API key
```bash
# Verify your key is set
cat ai-service/.env | grep OPENAI_API_KEY
```

### Problem: Port Already in Use
**Solution**: Change ports in docker-compose.yml or stop conflicting services
```bash
# Check what's using port 3000
netstat -tulpn | grep :3000
```

### Problem: MongoDB Connection Failed
**Solution**: Ensure MongoDB is running
```bash
# Check MongoDB container
docker ps | grep mongo
```

## 📱 What You Get After Setup

✅ **Frontend Dashboard** - Modern React interface  
✅ **AI-Powered Search** - Semantic legal document search  
✅ **Document Analysis** - AI summarization and judgment analysis  
✅ **User Management** - Authentication and role-based access  
✅ **Service Monitoring** - Real-time health status  
✅ **API Documentation** - Full REST API endpoints  

## 🎉 Next Steps

1. **Add Your Data**: Import your legal documents
2. **Customize AI**: Fine-tune models for your domain
3. **Deploy to Cloud**: Use our deployment scripts for production
4. **Explore Features**: Try all AI-powered capabilities

## 📞 Need Help?

- 📖 Read the full [DEPLOYMENT.md](./DEPLOYMENT.md) guide
- 🔍 Check service logs: `docker-compose logs -f`
- 📧 Create an issue for bugs or questions
- 💬 Join our community discussions

---

**🚀 Your Legal Search Engine is ready!** Start revolutionizing your legal research workflow today.
