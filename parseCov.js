const fs = require('fs');
const content = fs.readFileSync('test_coverage.json', 'utf8');
const startIdx = content.indexOf('{');
const data = JSON.parse(content.substring(startIdx));
const cl = data.result.codecoverage.find(c => c.name === 'CreateCommissionDeatilUpdated');
console.log('Uncovered lines:', cl.uncoveredLines.join(', '));
