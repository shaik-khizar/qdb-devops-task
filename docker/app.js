const http = require('http');
const os = require('os');

const server = http.createServer((req, res) => {
  const hostname = os.hostname();
  const timestamp = new Date().toISOString();
  
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ 
      status: 'healthy', 
      hostname: hostname,
      timestamp: timestamp,
      uptime: process.uptime()
    }));
  } else if (req.url === '/') {
    res.writeHead(200, { 'Content-Type': 'text/html' });
    res.end(`
      <!DOCTYPE html>
      <html>
      <head>
        <title>QDB DevOps Application 2026</title>
        <style>
          body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
          }
          .container {
            background: white;
            border-radius: 10px;
            padding: 40px;
            box-shadow: 0 10px 25px rgba(0,0,0,0.2);
            max-width: 500px;
            text-align: center;
          }
          h1 {
            color: #667eea;
            margin: 0 0 10px 0;
          }
          .info {
            background: #f5f5f5;
            border-left: 4px solid #667eea;
            padding: 15px;
            margin: 20px 0;
            text-align: left;
            border-radius: 5px;
          }
          .info p {
            margin: 8px 0;
            font-size: 14px;
            color: #333;
          }
          .label {
            font-weight: bold;
            color: #667eea;
          }
          a {
            display: inline-block;
            margin-top: 20px;
            padding: 10px 20px;
            background: #667eea;
            color: white;
            text-decoration: none;
            border-radius: 5px;
            transition: background 0.3s;
          }
          a:hover {
            background: #764ba2;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <h1>🚀 QDB DevOps Application</h1>
          <p style="color: #666; font-size: 14px;">Deployed on Kubernetes with Azure DevOps</p>
          
          <div class="info">
            <p><span class="label">Pod Hostname:</span> ${hostname}</p>
            <p><span class="label">Timestamp:</span> ${timestamp}</p>
            <p><span class="label">Runtime:</span> Node.js ${process.version}</p>
            <p><span class="label">Status:</span> ✅ Running Healthy</p>
          </div>
          
          <p style="color: #666; font-size: 13px;">
            This app is running in a Docker container on Kubernetes (AKS)<br/>
            Infrastructure managed by Terraform and deployed via Azure Pipelines
          </p>
          
          <a href="/health">Check Health Endpoint</a>
        </div>
      </body>
      </html>
    `);
  } else {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not Found' }));
  }
});

const PORT = process.env.PORT || 8080;
server.listen(PORT, () => {
  console.log(`✅ Server running on port ${PORT}`);
  console.log(`📍 Hostname: ${os.hostname()}`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('⚠️  SIGTERM received, shutting down gracefully...');
  server.close(() => {
    console.log('✅ Server closed');
    process.exit(0);
  });
});

process.on('SIGINT', () => {
  console.log('⚠️  SIGINT received, shutting down gracefully...');
  server.close(() => {
    console.log('✅ Server closed');
    process.exit(0);
  });
});