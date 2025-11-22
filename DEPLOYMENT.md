# Legal Search Engine - Deployment Guide

This comprehensive guide will help you deploy the Legal Search Engine with all AI services and API placeholders properly configured.

## 🚀 Quick Start

### Prerequisites
- Docker Desktop (Windows/Mac) or Docker + Docker Compose (Linux)
- OpenAI API Key (for AI functionality)
- Git (for cloning the repository)

### One-Command Deployment

```bash
# Clone the repository
git clone <repository-url>
cd legal-search-engine

# Deploy in development mode
./scripts/deploy.sh

# Or on Windows
.\scripts\deploy.ps1
```

## 📋 System Architecture

The Legal Search Engine consists of:

- **Frontend** (React): User interface at `http://localhost:3000`
- **Backend API** (Node.js/Express): REST API at `http://localhost:5000`
- **AI Service** (Python/Flask): AI-powered features at `http://localhost:5001`
- **MongoDB**: Vector database for semantic search at `mongodb://localhost:27017`
- **Nginx** (Production): Reverse proxy for production deployment

## 🔧 Configuration

### 1. Environment Variables

Copy the example environment files and configure them:

```bash
# Backend configuration
cp backend/.env.example backend/.env

# AI Service configuration  
cp ai-service/.env.example ai-service/.env

# Frontend configuration
cp frontend/.env.example frontend/.env
```

### 2. Required API Keys

#### OpenAI API Key (Required for AI features)
Edit `ai-service/.env`:
```env
OPENAI_API_KEY=sk-your-actual-openai-api-key-here
```

Get your API key from: https://platform.openai.com/api-keys

#### Optional Services
```env
# Google Analytics (optional)
REACT_APP_GOOGLE_ANALYTICS_ID=GA-XXXXXXXXX

# Email notifications (optional)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-email@gmail.com
SMTP_PASS=your-app-password
```

## 🐳 Docker Deployment

### Development Mode

```bash
# Deploy all services with development frontend
docker-compose up -d --build
```

Services will be available at:
- Frontend: http://localhost:3000
- Backend API: http://localhost:5000/api
- AI Service: http://localhost:5001
- MongoDB: mongodb://localhost:27017

### Production Mode

```bash
# Deploy with nginx reverse proxy
docker-compose --profile production up -d --build
```

Services will be available at:
- Application: http://localhost (via nginx)
- HTTPS: http://localhost:443 (if SSL certificates are configured)

## 📝 Step-by-Step Manual Deployment

### 1. Database Setup

```bash
# Start MongoDB
docker-compose up -d mongodb

# Wait for MongoDB to be ready
docker-compose logs -f mongodb

# Initialize database with sample data
docker-compose exec mongodb mongosh legal-search --file scripts/init-mongo.js
```

### 2. Backend API

```bash
# Install dependencies
cd backend
npm install

# Start the backend
npm start

# Or with Docker
docker-compose up -d backend
```

### 3. AI Service

```bash
# Install Python dependencies
cd ai-service
pip install -r requirements.txt

# Start the AI service
python app_improved.py

# Or with Docker
docker-compose up -d ai-service
```

### 4. Frontend

```bash
# Install dependencies
cd frontend
npm install

# Start development server
npm start

# Or with Docker
docker-compose up -d frontend
```

## 🔍 Service Health Checks

### Check All Services
```bash
# Backend health
curl http://localhost:5000/api/health

# AI Service health
curl http://localhost:5001/health

# Frontend
curl http://localhost:3000
```

### View Service Status
```bash
# Check all containers
docker-compose ps

# View logs
docker-compose logs -f [service-name]
```

## 🛠️ Troubleshooting

### Common Issues

#### 1. AI Service Fails to Start
**Problem**: Missing OpenAI API key
```bash
# Check AI service logs
docker-compose logs ai-service

# Fix: Add your OpenAI API key to ai-service/.env
echo "OPENAI_API_KEY=sk-your-key-here" >> ai-service/.env
```

#### 2. MongoDB Connection Issues
**Problem**: Backend can't connect to MongoDB
```bash
# Check MongoDB status
docker-compose exec mongodb mongosh --eval "db.adminCommand('ping')"

# Restart backend
docker-compose restart backend
```

#### 3. Frontend Can't Reach APIs
**Problem**: CORS or network issues
```bash
# Check backend CORS configuration
grep CORS_ORIGIN backend/.env

# Verify service URLs
curl http://localhost:5000/api/health
curl http://localhost:5001/health
```

#### 4. Port Conflicts
**Problem**: Ports already in use
```bash
# Check what's using the ports
netstat -tulpn | grep :3000
netstat -tulpn | grep :5000
netstat -tulpn | grep :5001

# Stop conflicting services or change ports
```

### Debug Mode

Enable debug logging:
```bash
# Set debug environment
export LOG_LEVEL=debug

# View detailed logs
docker-compose logs -f --tail=100
```

## 🔒 Security Configuration

### Production Security

1. **Change Default Passwords**
```bash
# Update MongoDB credentials
# Edit docker-compose.yml
MONGO_INITDB_ROOT_PASSWORD=your_secure_password

# Update JWT secret
# Edit backend/.env
JWT_SECRET=your_super_secure_jwt_secret_here
```

2. **Enable HTTPS**
```bash
# Add SSL certificates to nginx/ssl/
# Configure nginx/nginx.conf for HTTPS
```

3. **Firewall Rules**
```bash
# Only expose necessary ports
# 80/443 for nginx
# Block direct access to internal services
```

## 📊 Monitoring

### Application Monitoring

```bash
# View resource usage
docker stats

# Check service health
curl http://localhost:5000/api/health
curl http://localhost:5001/health
```

### Log Management

```bash
# View all logs
docker-compose logs

# Follow specific service logs
docker-compose logs -f backend
docker-compose logs -f ai-service
docker-compose logs -f frontend
```

## 🚀 Production Deployment

### Cloud Deployment (AWS/GCP/Azure)

1. **Prepare Cloud Environment**
```bash
# Install Docker on cloud server
# Configure security groups/firewall
# Set up domain and SSL certificates
```

2. **Deploy with Docker Compose**
```bash
# Copy files to server
scp -r legal-search-engine/ user@server:/path/

# Deploy on cloud server
cd /path/legal-search-engine
./scripts/deploy.sh production
```

3. **Configure Domain**
```bash
# Update nginx configuration
# Set up DNS records
# Configure SSL certificates
```

### Environment-Specific Configurations

#### Development
```env
NODE_ENV=development
FLASK_ENV=development
DEBUG=true
LOG_LEVEL=debug
```

#### Production
```env
NODE_ENV=production
FLASK_ENV=production
DEBUG=false
LOG_LEVEL=info
```

## 🔄 Updates and Maintenance

### Update Application
```bash
# Pull latest changes
git pull origin main

# Rebuild and restart services
docker-compose down
docker-compose up -d --build
```

### Database Backups
```bash
# Backup MongoDB
docker-compose exec mongodb mongodump --out /backup

# Restore MongoDB
docker-compose exec mongodb mongorestore /backup
```

### Scale Services
```bash
# Scale backend instances
docker-compose up -d --scale backend=3

# Scale AI service instances
docker-compose up -d --scale ai-service=2
```

## 📞 Support

### Getting Help

1. **Check Logs**: Always check service logs first
2. **Health Checks**: Verify all services are healthy
3. **Configuration**: Ensure all environment variables are set
4. **Network**: Check network connectivity between services

### Useful Commands

```bash
# Restart all services
docker-compose restart

# Rebuild specific service
docker-compose up -d --build backend

# Access service container
docker-compose exec backend bash

# Clean up unused resources
docker system prune -f
```

## 🎯 Next Steps

After successful deployment:

1. **Add Real Data**: Import your actual legal documents
2. **Configure Authentication**: Set up user authentication
3. **Customize AI Models**: Fine-tune models for your domain
4. **Set Up Monitoring**: Configure application monitoring
5. **Enable Backups**: Set up automated database backups

## 📚 Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [OpenAI API Documentation](https://platform.openai.com/docs)
- [MongoDB Documentation](https://docs.mongodb.com/)
- [React Documentation](https://reactjs.org/docs/)

---

**🎉 Congratulations!** Your Legal Search Engine is now deployed with all AI services fully functional.
