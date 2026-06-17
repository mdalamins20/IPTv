import { useQuery } from '@tanstack/react-query';
import { collection, getDocs } from 'firebase/firestore';
import { db } from '../firebase';

const getTagsFromFilename = (filename) => {
  let country = 'Global';
  let genre = 'General';
  
  if (!filename) return { country, genre };
  
  const lowerFile = filename.toLowerCase();
  
  if (lowerFile.includes('playlist_zz_')) {
    if (lowerFile.includes('movie')) genre = 'Movies';
    else if (lowerFile.includes('news')) genre = 'News';
    else if (lowerFile.includes('documentar')) genre = 'Documentaries';
    else if (lowerFile.includes('vod')) genre = 'VOD';
  } else if (lowerFile.startsWith('playlist_')) {
    const name = lowerFile.replace('playlist_', '').replace('.m3u8', '').replace('.m3u', '');
    country = name.split('_').map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
  } else if (lowerFile.includes('sports')) {
    genre = 'Sports';
  } else if (lowerFile.includes('ayna')) {
    country = 'Bangladesh';
  }
  
  return { country, genre };
};

const parseM3U = (m3uData, filename = '') => {
  const { country: defaultCountry, genre: defaultGenre } = getTagsFromFilename(filename);
  const lines = m3uData.split('\n');
  const channels = [];
  let currentChannel = {};

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim();
    if (line.startsWith('#EXTINF')) {
      const nameParts = line.split(',');
      const name = nameParts.length > 1 ? nameParts[1] : 'Unknown Channel';
      
      let logo = '';
      const logoMatch = line.match(/tvg-logo="(.*?)"/);
      if (logoMatch && logoMatch[1]) {
        logo = logoMatch[1];
      }
      
      let group = 'General';
      const groupMatch = line.match(/group-title="(.*?)"/);
      if (groupMatch && groupMatch[1]) {
        group = groupMatch[1];
      }

      let genre = defaultGenre;
      let country = defaultCountry;
      
      const lowerGroup = group.toLowerCase();
      if (lowerGroup.includes('sport')) genre = 'Sports';
      else if (lowerGroup.includes('news')) genre = 'News';
      else if (lowerGroup.includes('movie')) genre = 'Movies';
      else if (lowerGroup.includes('music')) genre = 'Music';
      else if (lowerGroup.includes('kids')) genre = 'Kids';
      
      if (lowerGroup.includes('bangla') || lowerGroup.includes('bd')) country = 'Bangladesh';
      else if (lowerGroup.includes('india') || lowerGroup.includes('hindi')) country = 'India';

      if (genre === 'General' && defaultCountry === 'Global' && group !== 'General') {
        genre = group;
      }

      currentChannel = { name, logo, group, genre, country };
    } else if (line.startsWith('http')) {
      currentChannel.url = line;
      currentChannel.name = currentChannel.name || 'Unknown Channel';
      currentChannel.genre = currentChannel.genre || defaultGenre;
      currentChannel.country = currentChannel.country || defaultCountry;
      currentChannel.group = currentChannel.group || 'General';
      channels.push(currentChannel);
      currentChannel = {};
    }
  }
  return channels;
};

const fetchPlaylistsFromFirebase = async () => {
  try {
    const snapshot = await getDocs(collection(db, 'playlists'));
    const playlistFiles = [];
    snapshot.forEach(doc => playlistFiles.push({ id: doc.id, ...doc.data() }));
    
    if (playlistFiles.length > 0) {
      let combinedChannels = [];
      // Fetch content for each playlist concurrently
      const fetchPromises = playlistFiles.map(async (file) => {
        if (file.url) {
          try {
            const res = await fetch(file.url);
            if (res.ok) {
              const text = await res.text();
              combinedChannels = combinedChannels.concat(parseM3U(text, file.name));
            }
          } catch (e) {
            console.error(`Failed to fetch playlist ${file.name}`, e);
          }
        } else if (file.content) {
          // Legacy support for playlists stored as text in Firestore
          combinedChannels = combinedChannels.concat(parseM3U(file.content, file.name));
        }
      });
      
      await Promise.all(fetchPromises);
      
      if (combinedChannels.length > 0) {
        return deduplicateChannels(combinedChannels);
      }
    }
  } catch (err) {
    console.error('Failed to load playlists from Firebase:', err);
  }

  return [];
};

const deduplicateChannels = (channels) => {
  const uniqueMap = new Map();
  channels.forEach(channel => {
    const cleanName = channel.name.trim().toLowerCase();
    if (!uniqueMap.has(cleanName)) {
      uniqueMap.set(cleanName, channel);
    }
  });
  return Array.from(uniqueMap.values());
};

export const usePlaylists = () => {
  return useQuery({
    queryKey: ['playlists'],
    queryFn: fetchPlaylistsFromFirebase,
  });
};
