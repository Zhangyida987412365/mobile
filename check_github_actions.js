const https = require('https');

https.get({
  hostname: 'api.github.com',
  path: '/repos/Zhangyida987412365/mobile/actions/runs',
  headers: { 'User-Agent': 'Node.js' }
}, (res) => {
  let data = '';
  res.on('data', chunk => data += chunk);
  res.on('end', () => {
    const runs = JSON.parse(data).workflow_runs;
    if (runs && runs.length > 0) {
      const latestRun = runs[0];
      console.log('Latest Run ID:', latestRun.id);
      console.log('Conclusion:', latestRun.conclusion);
      
      // Fetch jobs for this run
      https.get({
        hostname: 'api.github.com',
        path: `/repos/Zhangyida987412365/mobile/actions/runs/${latestRun.id}/jobs`,
        headers: { 'User-Agent': 'Node.js' }
      }, (res2) => {
        let data2 = '';
        res2.on('data', chunk => data2 += chunk);
        res2.on('end', () => {
          const jobs = JSON.parse(data2).jobs;
          if (jobs && jobs.length > 0) {
            jobs.forEach(job => {
              console.log(`Job Name: ${job.name}, Status: ${job.status}, Conclusion: ${job.conclusion}`);
              job.steps.forEach(step => {
                if (step.conclusion === 'failure') {
                  console.log(`Failed Step: ${step.name}`);
                }
              });
            });
          }
        });
      });
    } else {
      console.log('No runs found.');
    }
  });
}).on('error', console.error);
