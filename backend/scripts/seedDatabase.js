require('dotenv').config();
const mongoose = require('mongoose');
const { faker } = require('@faker-js/faker');
const Case = require('../models/Case');
const User = require('../models/User');

// Connect to MongoDB
mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/legal-search', {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

const db = mongoose.connection;

db.on('error', console.error.bind(console, 'MongoDB connection error:'));
db.once('open', async () => {
  console.log('Connected to MongoDB');
  
  try {
    // Clear existing data
    await Case.deleteMany({});
    console.log('Cleared existing cases');
    
    // Create sample users if they don't exist
    const adminUser = await User.findOne({ username: 'admin' });
    let adminId;
    
    if (!adminUser) {
      const newAdmin = new User({
        username: 'admin',
        password: 'admin123',
        role: 'admin'
      });
      await newAdmin.save();
      adminId = newAdmin._id;
      console.log('Created admin user');
    } else {
      adminId = adminUser._id;
    }
    
    // Sample data for different legal domains
    const legalDomains = [
      'Contract Law',
      'Intellectual Property',
      'Employment Law',
      'Corporate Law',
      'Tax Law',
      'Criminal Law',
      'Family Law',
      'Real Estate',
      'Banking & Finance',
      'International Trade'
    ];
    
    const courts = [
      'Supreme Court of India',
      'Delhi High Court',
      'Bombay High Court',
      'Madras High Court',
      'Kolkata High Court',
      'Karnataka High Court',
      'Commercial Court, Mumbai',
      'Commercial Court, Delhi',
      'National Company Law Tribunal',
      'National Consumer Disputes Redressal Commission'
    ];
    
    const sections = [
      'Section 73 - Compensation for breach of contract',
      'Section 74 - Penalty for breach of contract',
      'Section 34 - Arbitration agreement',
      'Section 138 - Negotiable Instruments Act',
      'Section 420 - Cheating and dishonesty',
      'Section 498A - Cruelty to wife',
      'Section 302 - Punishment for murder',
      'Section 376 - Punishment for rape',
      'Section 406 - Criminal breach of trust',
      'Section 120B - Criminal conspiracy'
    ];
    
    const caseTypes = [
      'Breach of Contract',
      'Intellectual Property Infringement',
      'Wrongful Termination',
      'Tax Evasion',
      'Fraud',
      'Copyright Violation',
      'Trademark Dispute',
      'Shareholder Dispute',
      'Insolvency',
      'Consumer Complaint'
    ];
    
    const generateRandomJudgment = (caseTitle) => {
      const paragraphs = [];
      const numParagraphs = faker.datatype.number({ min: 3, max: 8 });
      
      for (let i = 0; i < numParagraphs; i++) {
        paragraphs.push(faker.lorem.paragraphs(faker.datatype.number({ min: 2, max: 5 }), '\n\n'));
      }
      
      return {
        caseTitle,
        facts: faker.lorem.paragraphs(3, '\n\n'),
        issues: Array(faker.datatype.number({ min: 1, max: 3 }))
          .fill()
          .map(() => faker.lorem.sentence()),
        arguments: {
          appellant: faker.lorem.paragraphs(2, '\n\n'),
          respondent: faker.lorem.paragraphs(2, '\n\n'),
        },
        analysis: paragraphs.join('\n\n'),
        decision: faker.helpers.arrayElement([
          'Appeal allowed',
          'Appeal dismissed',
          'Case remanded',
          'Case dismissed',
          'Judgment in favor of the petitioner',
          'Judgment in favor of the respondent'
        ]),
        date: faker.date.past(10).toISOString().split('T')[0],
      };
    };
    
    const generateCaseSummary = (caseData) => {
      const { caseTitle, issues, decision } = caseData;
      return `In the matter of ${caseTitle}, the court considered ${issues.length} key issues. ` +
        `After careful consideration of the arguments presented by both parties, the court ${decision.toLowerCase()}. ` +
        `This case sets an important precedent in ${faker.helpers.arrayElement(legalDomains)}.`;
    };
    
    const cases = [];
    const numCases = 20;
    
    for (let i = 0; i < numCases; i++) {
      const caseType = faker.helpers.arrayElement(caseTypes);
      const caseTitle = `${faker.company.name()} vs ${faker.company.name()}`;
      const judgment = generateRandomJudgment(caseTitle);
      const summary = generateSummary(judgment);
      
      const caseData = {
        case_title: caseTitle,
        court: faker.helpers.arrayElement(courts),
        year: faker.date.past(10).getFullYear(),
        summary: summary,
        judgment_text: JSON.stringify(judgment, null, 2),
        sections: faker.helpers.arrayElements(
          sections,
          faker.datatype.number({ min: 1, max: 3 })
        ),
        tags: [
          caseType,
          faker.helpers.arrayElement(legalDomains),
          ...faker.helpers.arrayElements(
            legalDomains.filter(d => d !== legalDomains[0]),
            faker.datatype.number({ min: 1, max: 2 })
          )
        ],
        user: adminId,
        created_at: faker.date.past(2),
        updated_at: faker.date.recent()
      };
      
      cases.push(caseData);
      
      // Log progress
      if ((i + 1) % 5 === 0 || i === 0) {
        console.log(`Generated ${i + 1}/${numCases} cases`);
      }
    }
    
    // Insert cases into database
    await Case.insertMany(cases);
    console.log(`Successfully inserted ${cases.length} cases`);
    
    // Close the connection
    mongoose.connection.close();
    console.log('Database connection closed');
    
  } catch (error) {
    console.error('Error seeding database:', error);
    process.exit(1);
  }
});

// Helper function to generate a more natural summary
function generateSummary(judgment) {
  const { caseTitle, issues, decision } = judgment;
  
  const outcomes = [
    `The court ruled in favor of ${faker.company.name()}`,
    `The judgment established important precedents in ${faker.helpers.arrayElement(legalDomains)}`,
    `This case clarified the interpretation of ${faker.helpers.arrayElement(sections).split(' - ')[0]}`,
    `The decision has significant implications for ${faker.helpers.arrayElement(legalDomains)} cases`,
    `The court emphasized the importance of ${faker.lorem.words(3)} in such matters`
  ];
  
  return `In ${caseTitle}, the court addressed ${issues.length} key issues regarding ${faker.helpers.arrayElement(legalDomains)}. ` +
    `After careful consideration, the court ${decision.toLowerCase()}. ` +
    `${faker.helpers.arrayElement(outcomes)}. ` +
    `This judgment is particularly relevant for ${faker.helpers.arrayElement(['corporate entities', 'individuals', 'government bodies', 'small businesses'])} ` +
    `in cases involving ${faker.helpers.arrayElement(legalDomains)}.`;
}

// Handle unhandled promise rejections
process.on('unhandledRejection', (err) => {
  console.error('Unhandled Rejection:', err);
  process.exit(1);
});
