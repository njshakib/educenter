const express = require('express');
const cors = require('cors');
const { buildSchema } = require('graphql');
const { createHandler } = require('graphql-http/lib/use/express');

const app = express();
app.use(cors());
const path = require('path');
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