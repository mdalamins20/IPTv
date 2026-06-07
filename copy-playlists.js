import fs from 'fs';
import path from 'path';

const sourceDir = 'C:\\Users\\muham\\Desktop\\MouseWithoutBorders\\IPTV-master\\IPTV-master\\playlists';
const destDir = path.join(process.cwd(), 'public', 'playlists');

// Also copy the main playlist if needed
const mainPlaylistSource = 'C:\\Users\\muham\\Desktop\\MouseWithoutBorders\\IPTV-master\\IPTV-master\\playlist.m3u8';
const mainPlaylistDest = path.join(process.cwd(), 'public', 'playlist.m3u8');

if (!fs.existsSync(destDir)) {
  fs.mkdirSync(destDir, { recursive: true });
}

try {
  // Copy main playlist
  if (fs.existsSync(mainPlaylistSource)) {
    fs.copyFileSync(mainPlaylistSource, mainPlaylistDest);
    console.log('Copied main playlist.m3u8');
  }

  // Copy all playlists from subfolder
  if (fs.existsSync(sourceDir)) {
    const files = fs.readdirSync(sourceDir);
    let count = 0;
    for (const file of files) {
      if (file.endsWith('.m3u') || file.endsWith('.m3u8')) {
        const srcPath = path.join(sourceDir, file);
        const destPath = path.join(destDir, file);
        fs.copyFileSync(srcPath, destPath);
        count++;
      }
    }
    console.log(`Copied ${count} playlist files from Desktop to public/playlists.`);
    
    // Create an index file containing the list of all playlists in the public/playlists folder
    const allFiles = fs.readdirSync(destDir);
    const playlistIndex = allFiles.filter(f => f.endsWith('.m3u') || f.endsWith('.m3u8'));
    fs.writeFileSync(path.join(process.cwd(), 'public', 'playlists_index.json'), JSON.stringify(playlistIndex, null, 2));
    console.log('Created playlists_index.json with ' + playlistIndex.length + ' files');

    // Copy logo
    const logoSrc = 'C:\\Users\\muham\\.gemini\\antigravity-ide\\brain\\8e21b62c-637d-4ce9-a01e-6bdf47d05479\\alo_iptv_logo_1780738992691.png';
    const logoDest = path.join(process.cwd(), 'public', 'logo.png');
    if (fs.existsSync(logoSrc)) {
      fs.copyFileSync(logoSrc, logoDest);
      console.log('Copied generated logo.');
    }
  } else {
    console.log('Source directory not found:', sourceDir);
  }
} catch (err) {
  console.error('Error copying files:', err);
}
