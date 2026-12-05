require('dotenv').config();
const path = require('path');
const express = require('express');
const cors = require('cors');
const { buildSchema } = require('graphql');
const { createHandler } = require('graphql-http/lib/use/express');

const app = express();
app.use(cors());

// Pages built with Sass (only matters if the site folder exists)
app.use('/site', express.static(path.join(__dirname, 'site')));

const batches = [
  {
    id: 1,
    name: 'Prahaar Batch',
    tag: 'পূর্ণাঙ্গ সিলেবাস',
    lang: 'বাংলা মাধ্যম',
    desc: 'এসএসসি ২০২৭ এর জন্য মধ্যবর্তী রিভিশন ব্যাচ',
    oldPrice: '১৮৭৫',
    newPrice: '১০৮৩',
    color: '#EF4444',
  },
  {
    id: 2,
    name: 'Utkorsho Batch',
    tag: 'বিজ্ঞান বিভাগ',
    lang: 'বাংলা মাধ্যম',
    desc: 'পদার্থ, রসায়ন ও জীববিজ্ঞানের সম্পূর্ণ কোর্স',
    oldPrice: '২২০০',
    newPrice: '১২৫০',
    color: '#6366F1',
  },
  {
    id: 3,
    name: 'Sorbo Batch',
    tag: 'গণিত',
    lang: 'বাংলা মাধ্যম',
    desc: 'সাধারণ গণিত ও উচ্চতর গণিতের সম্পূর্ণ প্রস্তুতি',
    oldPrice: '১৫০০',
    newPrice: '৯৯০',
    color: '#10B981',
  },
  {
    id: 4,
    name: 'Joy Batch',
    tag: 'ইংরেজি',
    lang: 'বাংলা মাধ্যম',
    desc: 'গ্রামার, কম্পোজিশন ও রিডিং স্কিলের কোর্স',
    oldPrice: '১২০০',
    newPrice: '৭৯০',
    color: '#F59E0B',
  },
  {
    id: 5,
    name: 'Agami Batch',
    tag: 'পূর্ণাঙ্গ সিলেবাস',
    lang: 'বাংলা মাধ্যম',
    desc: 'এসএসসি ২০২৭ এর জন্য ফাইনাল মডেল টেস্ট ব্যাচ',
    oldPrice: '২৫০০',
    newPrice: '১৪৯০',
    color: '#EC4899',
  },
  {
    id: 6,
    name: 'Dipto Batch',
    tag: 'ICT ও বাংলা',
    lang: 'বাংলা মাধ্যম',
    desc: 'আইসিটি ও বাংলা প্রথম-দ্বিতীয় পত্রের সম্পূর্ণ কোর্স',
    oldPrice: '১৪০০',
    newPrice: '৮৯০',
    color: '#06B6D4',
  },
];

// Shared by the REST endpoint and the GraphQL resolver
function paginate(page, limit) {
  const start = (page - 1) * limit;
  return {
    page,
    limit,
    total: batches.length,
    hasMore: start + limit < batches.length,
    data: batches.slice(start, start + limit),
  };
}

// ---------- REST: GET /api/batches?page=1&limit=2 ----------
app.get('/api/batches', (req, res) => {
  const page = parseInt(req.query.page) || 1;
  const limit = parseInt(req.query.limit) || 2;
  res.json(paginate(page, limit));
});

// ---------- REST: POST /api/ask (Gemini doubt solver) ----------
const GEMINI_KEY = process.env.GEMINI_API_KEY;
const GEMINI_MODEL = process.env.GEMINI_MODEL || 'gemini-2.5-flash';

app.post('/api/ask', express.json(), async (req, res) => {
  if (!GEMINI_KEY) {
    return res
      .status(500)
      .json({ error: 'GEMINI_API_KEY is not set on the server' });
  }

  const { messages, className } = req.body || {};
  if (!Array.isArray(messages) || messages.length === 0) {
    return res.status(400).json({ error: 'messages is required' });
  }

  // Keep the last 10 messages, text only, limited length
  const contents = messages.slice(-10).map((m) => ({
    role: m.role === 'model' ? 'model' : 'user',
    parts: [{ text: String(m.text || '').slice(0, 1500) }],
  }));
  // The conversation sent to Gemini must start with a user message
  while (contents.length > 0 && contents[0].role === 'model') {
    contents.shift();
  }
  if (contents.length === 0) {
    return res.status(400).json({ error: 'no user message found' });
  }

  const systemText =
    `You are a friendly study helper for Bangladeshi students (${className || 'Class 6-10'}, NCTB curriculum). ` +
    'Answer in Bangla unless the student writes in English. ' +
    'Explain step by step in simple words and keep answers short. ' +
    'If the question is not about studies, politely say you only help with studies.';

  try {
    const response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': GEMINI_KEY,
        },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemText }] },
          contents,
        }),
      }
    );
    const data = await response.json();
    if (!response.ok) {
      return res
        .status(502)
        .json({ error: data?.error?.message || 'Gemini request failed' });
    }
    const answer = (data.candidates?.[0]?.content?.parts || [])
      .map((p) => p.text || '')
      .join('')
      .trim();
    res.json({ answer: answer || 'দুঃখিত, উত্তর পাওয়া যায়নি।' });
  } catch (e) {
    res.status(500).json({ error: 'Could not reach Gemini' });
  }
});

// ---------- GraphQL: POST /graphql ----------
const schema = buildSchema(`
  type Batch {
    id: Int!
    name: String!
    tag: String!
    lang: String!
    desc: String!
    oldPrice: String!
    newPrice: String!
    color: String!
  }

  type BatchPage {
    page: Int!
    limit: Int!
    total: Int!
    hasMore: Boolean!
    data: [Batch!]!
  }

  type Query {
    batches(page: Int = 1, limit: Int = 2): BatchPage!
  }
`);

const rootValue = {
  batches: ({ page, limit }) => paginate(page, limit),
};

app.use('/graphql', (req, res, next) => {
  console.log('GraphQL request received:', req.method);
  next();
});
app.all('/graphql', createHandler({ schema, rootValue }));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`API running on port ${PORT}`);
});