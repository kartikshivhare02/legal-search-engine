const mongoose = require('mongoose');

const caseSchema = new mongoose.Schema({
    case_title: {
        type: String,
        required: true,
        trim: true
    },
    court: {
        type: String,
        required: true,
        trim: true
    },
    year: {
        type: Number,
        required: true
    },
    summary: {
        type: String,
        required: true
    },
    judgment_text: {
        type: String,
        required: true
    },
    sections: [{
        type: String,
        trim: true
    }],
    tags: [{
        type: String,
        trim: true,
        lowercase: true
    }],
    created_at: {
        type: Date,
        default: Date.now
    },
    updated_at: {
        type: Date,
        default: Date.now
    }
});

// Update the updated_at timestamp before saving
caseSchema.pre('save', function(next) {
    this.updated_at = Date.now();
    next();
});

const Case = mongoose.model('Case', caseSchema);

module.exports = Case;
