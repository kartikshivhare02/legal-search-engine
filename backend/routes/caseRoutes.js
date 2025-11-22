const express = require('express');
const router = express.Router();
const { check, validationResult } = require('express-validator');
const { auth } = require('../middleware/auth');
const Case = require('../models/Case');
const User = require('../models/User');

// @route   GET api/cases
// @desc    Get all cases
// @access  Public
router.get('/', async (req, res) => {
    try {
        const cases = await Case.find().sort({ year: -1 });
        res.json(cases);
    } catch (err) {
        console.error(err.message);
        res.status(500).send('Server Error');
    }
});

// @route   GET api/cases/search
// @desc    Search cases
// @access  Public
router.get('/search', async (req, res) => {
    try {
        const { q } = req.query;
        
        // Basic search - will be enhanced with AI later
        const cases = await Case.find({
            $or: [
                { case_title: { $regex: q, $options: 'i' } },
                { summary: { $regex: q, $options: 'i' } },
                { tags: { $in: [new RegExp(q, 'i')] } }
            ]
        }).sort({ year: -1 });
        
        res.json(cases);
    } catch (err) {
        console.error(err.message);
        res.status(500).send('Server Error');
    }
});

// @route   GET api/cases/:id
// @desc    Get case by ID
// @access  Public
router.get('/:id', async (req, res) => {
    try {
        const caseDoc = await Case.findById(req.params.id);
        if (!caseDoc) {
            return res.status(404).json({ msg: 'Case not found' });
        }
        res.json(caseDoc);
    } catch (err) {
        console.error(err.message);
        if (err.kind === 'ObjectId') {
            return res.status(404).json({ msg: 'Case not found' });
        }
        res.status(500).send('Server Error');
    }
});

// @route   POST api/cases
// @desc    Add new case
// @access  Private (Admin)
router.post(
    '/',
    [
        auth,
        [
            check('case_title', 'Case title is required').not().isEmpty(),
            check('court', 'Court name is required').not().isEmpty(),
            check('year', 'Year is required').isNumeric(),
            check('summary', 'Summary is required').not().isEmpty(),
            check('judgment_text', 'Judgment text is required').not().isEmpty()
        ]
    ],
    async (req, res) => {
        const errors = validationResult(req);
        if (!errors.isEmpty()) {
            return res.status(400).json({ errors: errors.array() });
        }

        try {
            // Check if user is admin
            const user = await User.findById(req.user.id);
            if (user.role !== 'admin') {
                return res.status(401).json({ msg: 'Not authorized' });
            }

            const newCase = new Case({
                ...req.body,
                user: req.user.id
            });

            const caseDoc = await newCase.save();
            res.json(caseDoc);
        } catch (err) {
            console.error(err.message);
            res.status(500).send('Server Error');
        }
    }
);

// @route   PUT api/cases/:id
// @desc    Update case
// @access  Private (Admin)
router.put('/:id', auth, async (req, res) => {
    try {
        // Check if user is admin
        const user = await User.findById(req.user.id);
        if (user.role !== 'admin') {
            return res.status(401).json({ msg: 'Not authorized' });
        }

        const caseDoc = await Case.findByIdAndUpdate(
            req.params.id,
            { $set: req.body, updated_at: Date.now() },
            { new: true }
        );

        if (!caseDoc) {
            return res.status(404).json({ msg: 'Case not found' });
        }

        res.json(caseDoc);
    } catch (err) {
        console.error(err.message);
        res.status(500).send('Server Error');
    }
});

// @route   DELETE api/cases/:id
// @desc    Delete case
// @access  Private (Admin)
router.delete('/:id', auth, async (req, res) => {
    try {
        // Check if user is admin
        const user = await User.findById(req.user.id);
        if (user.role !== 'admin') {
            return res.status(401).json({ msg: 'Not authorized' });
        }

        const caseDoc = await Case.findById(req.params.id);

        if (!caseDoc) {
            return res.status(404).json({ msg: 'Case not found' });
        }

        await caseDoc.remove();
        res.json({ msg: 'Case removed' });
    } catch (err) {
        console.error(err.message);
        if (err.kind === 'ObjectId') {
            return res.status(404).json({ msg: 'Case not found' });
        }
        res.status(500).send('Server Error');
    }
});

module.exports = router;
