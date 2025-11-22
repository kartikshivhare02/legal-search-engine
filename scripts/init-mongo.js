// MongoDB initialization script
// This script runs when the MongoDB container starts for the first time

// Switch to the legal-search database
db = db.getSiblingDB('legal-search');

// Create collections with indexes
db.createCollection('cases');
db.createCollection('users');
db.createCollection('searches');
db.createCollection('favorites');

// Create indexes for better performance
db.cases.createIndex({ "case_title": "text", "summary": "text", "content": "text" });
db.cases.createIndex({ "jurisdiction": 1 });
db.cases.createIndex({ "year": 1 });
db.cases.createIndex({ "court": 1 });
db.cases.createIndex({ "keywords": 1 });

// Create vector search index (MongoDB 6.0+)
try {
  db.cases.createIndex({
    "embedding": "vectorSearch"
  }, {
    "name": "case_embeddings",
    "vectorSearchOptions": {
      "dimensions": 384,  // all-MiniLM-L6-v2 dimensions
      "similarity": "cosine"
    }
  });
  print("Created vector search index for embeddings");
} catch (e) {
  print("Vector search index creation failed (might already exist or unsupported version): " + e);
}

// Insert sample data
print("Inserting sample legal cases...");

const sampleCases = [
  {
    case_title: "Smith v. Johnson Contract Dispute",
    year: 2023,
    court: "Supreme Court",
    jurisdiction: "US",
    summary: "A landmark case addressing breach of contract issues in commercial transactions. The court ruled in favor of the plaintiff, establishing important precedents for contract interpretation.",
    content: "This case involves a complex commercial contract dispute between two corporations. The plaintiff alleged that the defendant breached several material terms of their agreement...",
    keywords: ["contract", "breach", "commercial", "precedent"],
    citations: ["[2023] USSC 123"],
    embedding: []  // Will be populated by AI service
  },
  {
    case_title: "Brown v. Board of Education II",
    year: 2022,
    court: "Court of Appeals",
    jurisdiction: "US",
    summary: "An important case addressing civil rights and equal protection under the law. The decision expanded upon previous rulings regarding discrimination.",
    content: "This case builds upon the foundation established in Brown v. Board of Education, addressing modern applications of equal protection principles...",
    keywords: ["civil rights", "discrimination", "equal protection"],
    citations: ["[2022] USCA 456"],
    embedding: []
  },
  {
    case_title: "TechCorp v. DataSystems IP Case",
    year: 2023,
    court: "Federal District Court",
    jurisdiction: "US",
    summary: "A significant intellectual property case involving software patents and copyright infringement in the technology sector.",
    content: "This intellectual property dispute centers on alleged patent infringement and copyright violations in enterprise software solutions...",
    keywords: ["intellectual property", "patents", "copyright", "technology"],
    citations: ["[2023] USDC 789"],
    embedding: []
  },
  {
    case_title: "Environmental Protection Agency v. Manufacturing Co.",
    year: 2023,
    court: "Supreme Court",
    jurisdiction: "US",
    summary: "A crucial environmental law case addressing regulatory authority and corporate responsibility for environmental compliance.",
    content: "This case examines the extent of the EPA's regulatory authority over industrial emissions and environmental compliance standards...",
    keywords: ["environmental law", "regulation", "compliance", "EPA"],
    citations: ["[2023] USSC 234"],
    embedding: []
  },
  {
    case_title: "Workers' Union v. MegaCorp Labor Dispute",
    year: 2022,
    court: "Court of Appeals",
    jurisdiction: "US",
    summary: "An important labor law case addressing collective bargaining rights and employer-employee relations in the modern workplace.",
    content: "This labor dispute involves questions of collective bargaining rights, unfair labor practices, and the scope of union authority...",
    keywords: ["labor law", "union", "collective bargaining", "employment"],
    citations: ["[2022] USCA 567"],
    embedding: []
  }
];

// Insert sample cases
const insertResult = db.cases.insertMany(sampleCases);
print(`Inserted ${insertResult.insertedCount} sample cases`);

// Insert sample users
const sampleUsers = [
  {
    username: "admin",
    email: "admin@legalsearch.com",
    password: "$2a$10$placeholder_hash_for_demo",  // This would be properly hashed
    role: "admin",
    created_at: new Date(),
    preferences: {
      theme: "light",
      notifications: true,
      search_history: true
    }
  },
  {
    username: "lawyer1",
    email: "lawyer1@firm.com",
    password: "$2a$10$placeholder_hash_for_demo",
    role: "user",
    created_at: new Date(),
    preferences: {
      theme: "dark",
      notifications: true,
      search_history: true
    }
  }
];

const userInsertResult = db.users.insertMany(sampleUsers);
print(`Inserted ${userInsertResult.insertedCount} sample users`);

// Create user for authentication
db.createUser({
  user: "legalapp",
  pwd: "legalapp_password",
  roles: [
    {
      role: "readWrite",
      db: "legal-search"
    }
  ]
});

print("Database initialization completed!");
print("Sample data inserted for demonstration purposes.");
print("In production, you would replace this with real case data.");
