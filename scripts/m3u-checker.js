const fs = require('fs');
const path = require('path');

const PLAYLISTS_DIR = path.join(__dirname, '../public/playlists');

// Function to safely check if an M3U stream URL is alive
async function checkUrl(url, timeoutMs = 8000) {
  try {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);
    
    const response = await fetch(url, { 
      method: 'GET',
      signal: controller.signal,
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept': '*/*'
      }
    });
    
    clearTimeout(timeout);
    
    // We immediately abort the body stream so we don't download large video files!
    if (response.body) {
      try {
        const reader = response.body.getReader();
        await reader.read(); // Just read the very first tiny chunk to ensure it streams
        await reader.cancel(); // Close the connection
      } catch (e) {
        // stream already closed or failed to read
      }
    }
    
    // 403 Forbidden or 401 Unauthorized usually means the server is alive 
    // but requires specific referrers or tokens. We keep them just in case.
    // 405 Method Not Allowed means the server is there but hates bots. We keep it.
    if (response.ok || response.status === 403 || response.status === 401 || response.status === 405) {
      return true;
    }
    // We aggressively delete 404 (Not Found), 502/503 (Gateway Error), 500 (Server Error)
    return false;
  } catch (error) {
    // Timeout or network failure (domain expired, DNS error, etc)
    return false;
  }
}

async function processM3uFile(filePath) {
  const content = fs.readFileSync(filePath, 'utf-8');
  const lines = content.split(/\r?\n/);
  
  const blocks = [];
  let currentBlock = [];
  let header = '';
  
  for (let line of lines) {
    line = line.trim();
    if (line === '') continue;
    
    if (line.startsWith('#EXTM3U')) {
      header = line;
      continue;
    }
    
    if (line.startsWith('#EXTINF')) {
      currentBlock = [line];
      continue;
    }
    
    if (line.startsWith('#')) {
      if (currentBlock.length > 0) currentBlock.push(line);
      continue;
    }
    
    // It's a URL line
    if (currentBlock.length > 0) {
      currentBlock.push(line);
      blocks.push({
        lines: currentBlock,
        url: line
      });
      currentBlock = [];
    }
  }
  
  console.log(`\n> Scanning ${path.basename(filePath)} (${blocks.length} channels)`);
  
  // Concurrently check URLs in batches
  const concurrency = 20; 
  const results = [];
  
  for (let i = 0; i < blocks.length; i += concurrency) {
    const batch = blocks.slice(i, i + concurrency);
    const checks = batch.map(async (block) => {
      const isAlive = await checkUrl(block.url);
      return { ...block, isAlive };
    });
    
    const batchResults = await Promise.all(checks);
    results.push(...batchResults);
    
    // Simple progress log
    process.stdout.write(`Progress: ${Math.min(i + concurrency, blocks.length)}/${blocks.length}\r`);
  }
  console.log('');
  
  const aliveBlocks = results.filter(b => b.isAlive);
  const deadCount = blocks.length - aliveBlocks.length;
  
  console.log(`=> Dead channels removed: ${deadCount}`);
  console.log(`=> Remaining channels: ${aliveBlocks.length}`);
  
  // Reconstruct file
  let newContent = header ? header + '\n' : '';
  for (let block of aliveBlocks) {
    newContent += block.lines.join('\n') + '\n';
  }
  
  fs.writeFileSync(filePath, newContent);
}

async function main() {
  if (!fs.existsSync(PLAYLISTS_DIR)) {
    console.log("Playlists directory not found: " + PLAYLISTS_DIR);
    return;
  }
  
  const files = fs.readdirSync(PLAYLISTS_DIR).filter(f => f.endsWith('.m3u') || f.endsWith('.m3u8'));
  console.log(`Found ${files.length} playlist files to check.`);
  
  for (const file of files) {
    await processM3uFile(path.join(PLAYLISTS_DIR, file));
  }
  
  console.log('\nAll checklists completed successfully!');
}

main().catch(err => {
  console.error("Checker encountered an error:", err);
  process.exit(1);
});
