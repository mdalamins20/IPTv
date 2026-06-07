import React, { useState, useEffect, useRef } from 'react';
import { Play, Pause, Search, Tv, Maximize, Volume2, VolumeX, SkipForward, SkipBack } from 'lucide-react';
import Hls from 'hls.js';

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

function parseM3U(m3uData, filename = '') {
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
}

export default function App() {
  const [channels, setChannels] = useState([]);
  const [filteredChannels, setFilteredChannels] = useState([]);
  const [currentChannelIndex, setCurrentChannelIndex] = useState(-1);
  const [searchQuery, setSearchQuery] = useState('');
  const [playlists, setPlaylists] = useState([]);
  const [selectedPlaylist, setSelectedPlaylist] = useState('');
  const [loading, setLoading] = useState(true);
  const [isPlaying, setIsPlaying] = useState(false);
  const [volume, setVolume] = useState(1);
  const [isMuted, setIsMuted] = useState(false);
  const [preferredQuality, setPreferredQuality] = useState('auto');
  const [currentChannelLevels, setCurrentChannelLevels] = useState([]);
  const [activeGenre, setActiveGenre] = useState('All');
  const [activeCountry, setActiveCountry] = useState('All');
  
  const videoRef = useRef(null);
  const containerRef = useRef(null);
  const hlsRef = useRef(null);
  const activeChannelRef = useRef(null);
  const controlsTimeoutRef = useRef(null);
  const stateRef = useRef({ channels: [], filteredChannels: [], currentChannelIndex: -1 });
  const [showControls, setShowControls] = useState(true);

  useEffect(() => {
    stateRef.current = { channels, filteredChannels, currentChannelIndex };
  });

  // Load playlists list and fetch all of them
  useEffect(() => {
    fetch('/playlists_index.json')
      .then(res => {
        if (!res.ok) throw new Error('No index found');
        return res.json();
      })
      .then(data => {
        setPlaylists(data);
        if (data.length > 0) {
          loadAllM3u(data);
        } else {
          // Fallback to old URL or aynaott.m3u
          loadSingleM3u('aynaott.m3u');
        }
      })
      .catch(() => {
        // Fallback to load current aynaott.m3u
        loadSingleM3u('aynaott.m3u');
      });
  }, []);

  const loadAllM3u = async (playlistFiles) => {
    setLoading(true);
    try {
      const fetchPromises = playlistFiles.map(file => fetch(`/playlists/${file}`).then(r => r.ok ? r.text().then(text => ({ text, filename: file })) : { text: '', filename: file }));
      const results = await Promise.all(fetchPromises);
      
      let combinedChannels = [];
      results.forEach(res => {
        if (res.text) {
          combinedChannels = combinedChannels.concat(parseM3U(res.text, res.filename));
        }
      });
      
      // Filter out duplicate channels by name
      const uniqueChannelsMap = new Map();
      combinedChannels.forEach(channel => {
        // We trim the name and convert to lowercase for better duplicate matching, but keep the original name
        const cleanName = channel.name.trim().toLowerCase();
        if (!uniqueChannelsMap.has(cleanName)) {
          uniqueChannelsMap.set(cleanName, channel);
        }
      });
      const uniqueChannels = Array.from(uniqueChannelsMap.values());
      
      setChannels(uniqueChannels);
      setFilteredChannels(uniqueChannels);
      if (uniqueChannels.length > 0) {
        setCurrentChannelIndex(0);
      }
    } catch (err) {
      console.error('Failed to load multiple playlists:', err);
    } finally {
      setLoading(false);
    }
  };

  const loadSingleM3u = async (url) => {
    setLoading(true);
    try {
      const response = await fetch(url);
      if (!response.ok) throw new Error('Network response was not ok');
      const text = await response.text();
      const parsedChannels = parseM3U(text);
      setChannels(parsedChannels);
      setFilteredChannels(parsedChannels);
      if (parsedChannels.length > 0) {
        setCurrentChannelIndex(0);
      }
    } catch (err) {
      console.error('Failed to load playlist:', err);
      // Try fallback to root level file if public/playlists fails
      if (url.startsWith('/playlists/')) {
        try {
          const fbResponse = await fetch(`/${url.split('/').pop()}`);
          const fbText = await fbResponse.text();
          const fbParsed = parseM3U(fbText);
          setChannels(fbParsed);
          setFilteredChannels(fbParsed);
          if (fbParsed.length > 0) {
            setCurrentChannelIndex(0);
          }
        } catch (e) {
          console.error('Fallback failed', e);
        }
      }
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    let result = channels;
    if (activeGenre !== 'All') {
      result = result.filter(c => c.genre === activeGenre);
    }
    if (activeCountry !== 'All') {
      result = result.filter(c => c.country === activeCountry);
    }
    if (searchQuery) {
      const lowerQ = searchQuery.toLowerCase();
      result = result.filter(c => c.name.toLowerCase().includes(lowerQ) || (c.genre && c.genre.toLowerCase().includes(lowerQ)) || (c.country && c.country.toLowerCase().includes(lowerQ)));
    }
    setFilteredChannels(result);
  }, [searchQuery, channels, activeGenre, activeCountry]);

  const currentChannel = channels[currentChannelIndex];
  const genres = ['All', ...new Set(channels.map(c => c.genre))].filter(Boolean).sort();
  const countries = ['All', ...new Set(channels.map(c => c.country))].filter(Boolean).sort();

  useEffect(() => {
    if (currentChannel && videoRef.current) {
      const video = videoRef.current;
      
      if (hlsRef.current) {
        hlsRef.current.destroy();
      }

      const handleDeadChannel = () => {
        console.log("Channel dead, skipping:", currentChannel.name);
        setChannels(prev => prev.filter(c => c.url !== currentChannel.url));
        if (currentChannelIndex >= channels.length - 1) {
          setCurrentChannelIndex(0);
        }
      };

      if (Hls.isSupported()) {
        const hls = new Hls({
          enableWorker: true,
          lowLatencyMode: true,
        });
        hlsRef.current = hls;
        hls.loadSource(currentChannel.url);
        hls.attachMedia(video);
        hls.on(Hls.Events.MANIFEST_PARSED, (event, data) => {
          if (data.levels && data.levels.length > 0) {
            setCurrentChannelLevels(data.levels);
            
            if (preferredQuality === 'auto') {
              hls.currentLevel = -1;
            } else if (preferredQuality === 'highest') {
              hls.currentLevel = data.levels.length - 1;
            } else {
              let targetIndex = -1;
              let targetHeight = parseInt(preferredQuality);
              for (let i = data.levels.length - 1; i >= 0; i--) {
                if (data.levels[i].height <= targetHeight) {
                  targetIndex = i;
                  break;
                }
              }
              if (targetIndex === -1) targetIndex = 0;
              hls.currentLevel = targetIndex;
            }
          } else {
            setCurrentChannelLevels([]);
          }
          video.play().then(() => setIsPlaying(true)).catch(e => console.log('Autoplay blocked:', e));
        });
        hls.on(Hls.Events.ERROR, (event, data) => {
          if (data.fatal) {
            handleDeadChannel();
          }
        });
      } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
        video.src = currentChannel.url;
        video.addEventListener('loadedmetadata', () => {
          video.play().then(() => setIsPlaying(true)).catch(e => console.log('Autoplay blocked:', e));
        });
        video.onerror = handleDeadChannel;
      }
      
      return () => {
        if (hlsRef.current) {
          hlsRef.current.destroy();
        }
      };
    }
  }, [currentChannelIndex, currentChannel, channels.length]);

  useEffect(() => {
    if (hlsRef.current && currentChannelLevels.length > 0) {
      if (preferredQuality === 'auto') {
        hlsRef.current.currentLevel = -1;
      } else if (preferredQuality === 'highest') {
        hlsRef.current.currentLevel = currentChannelLevels.length - 1;
      } else {
        let targetIndex = -1;
        let targetHeight = parseInt(preferredQuality);
        for (let i = currentChannelLevels.length - 1; i >= 0; i--) {
          if (currentChannelLevels[i].height <= targetHeight) {
            targetIndex = i;
            break;
          }
        }
        if (targetIndex === -1) targetIndex = 0;
        hlsRef.current.currentLevel = targetIndex;
      }
    }
  }, [preferredQuality, currentChannelLevels]);

  useEffect(() => {
    if (activeChannelRef.current) {
      activeChannelRef.current.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    }
  }, [currentChannelIndex]);

  useEffect(() => {
    const handleKeyDown = (e) => {
      if (document.activeElement.tagName === 'INPUT' || document.activeElement.tagName === 'SELECT') return;
      
      switch(e.key.toLowerCase()) {
        case ' ':
        case 'k':
          e.preventDefault();
          if (videoRef.current) {
            if (videoRef.current.paused) videoRef.current.play();
            else videoRef.current.pause();
          }
          break;
        case 'f':
          e.preventDefault();
          if (!document.fullscreenElement) {
            if (containerRef.current) containerRef.current.requestFullscreen().catch(() => {});
          } else {
            if (document.fullscreenElement) document.exitFullscreen();
          }
          break;
        case 'm':
          e.preventDefault();
          setIsMuted(prev => !prev);
          break;
        case 'arrowup':
          e.preventDefault();
          setVolume(prev => Math.min(1, prev + 0.1));
          setIsMuted(false);
          break;
        case 'arrowdown':
          e.preventDefault();
          setVolume(prev => Math.max(0, prev - 0.1));
          break;
        case 'arrowright': {
          e.preventDefault();
          const { channels, filteredChannels, currentChannelIndex } = stateRef.current;
          const currentFilteredIndex = filteredChannels.findIndex(c => c === channels[currentChannelIndex]);
          if (currentFilteredIndex !== -1 && filteredChannels.length > 0) {
            const nextIdx = (currentFilteredIndex + 1) % filteredChannels.length;
            setCurrentChannelIndex(channels.findIndex(c => c === filteredChannels[nextIdx]));
          } else if (channels.length > 0) {
            setCurrentChannelIndex((currentChannelIndex + 1) % channels.length);
          }
          break;
        }
        case 'arrowleft': {
          e.preventDefault();
          const { channels, filteredChannels, currentChannelIndex } = stateRef.current;
          const currentFilteredIndex = filteredChannels.findIndex(c => c === channels[currentChannelIndex]);
          if (currentFilteredIndex !== -1 && filteredChannels.length > 0) {
            const prevIdx = (currentFilteredIndex - 1 + filteredChannels.length) % filteredChannels.length;
            setCurrentChannelIndex(channels.findIndex(c => c === filteredChannels[prevIdx]));
          } else if (channels.length > 0) {
            setCurrentChannelIndex((currentChannelIndex - 1 + channels.length) % channels.length);
          }
          break;
        }
      }
    };
    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, []);

  useEffect(() => {
    if (videoRef.current) {
      videoRef.current.volume = volume;
      videoRef.current.muted = isMuted;
    }
  }, [volume, isMuted, currentChannelIndex]);

  const togglePlay = () => {
    if (videoRef.current) {
      if (videoRef.current.paused) {
        videoRef.current.play();
        setIsPlaying(true);
      } else {
        videoRef.current.pause();
        setIsPlaying(false);
      }
    }
  };

  const playNext = () => {
    const currentFilteredIndex = filteredChannels.findIndex(c => c === channels[currentChannelIndex]);
    if (currentFilteredIndex !== -1 && filteredChannels.length > 0) {
      const nextIdx = (currentFilteredIndex + 1) % filteredChannels.length;
      setCurrentChannelIndex(channels.findIndex(c => c === filteredChannels[nextIdx]));
    } else if (channels.length > 0) {
      setCurrentChannelIndex((currentChannelIndex + 1) % channels.length);
    }
  };

  const playPrev = () => {
    const currentFilteredIndex = filteredChannels.findIndex(c => c === channels[currentChannelIndex]);
    if (currentFilteredIndex !== -1 && filteredChannels.length > 0) {
      const prevIdx = (currentFilteredIndex - 1 + filteredChannels.length) % filteredChannels.length;
      setCurrentChannelIndex(channels.findIndex(c => c === filteredChannels[prevIdx]));
    } else if (channels.length > 0) {
      setCurrentChannelIndex((currentChannelIndex - 1 + channels.length) % channels.length);
    }
  };

  const toggleFullscreen = () => {
    if (!document.fullscreenElement) {
      if (containerRef.current) {
        containerRef.current.requestFullscreen().catch(err => {
          console.log(`Error attempting to enable fullscreen: ${err.message}`);
        });
      }
    } else {
      document.exitFullscreen();
    }
  };

  const handleMouseMove = () => {
    setShowControls(true);
    if (controlsTimeoutRef.current) clearTimeout(controlsTimeoutRef.current);
    controlsTimeoutRef.current = setTimeout(() => {
      setShowControls(false);
    }, 3000);
  };

  const handleMouseLeave = () => {
    if (controlsTimeoutRef.current) clearTimeout(controlsTimeoutRef.current);
    setShowControls(false);
  };

  if (loading) {
    return (
      <div className="loader-container">
        <div className="loader"></div>
        <p>Loading premium channels...</p>
      </div>
    );
  }

  return (
    <div className="app-container">
      {/* Sidebar */}
      <div className="sidebar">
        <div className="sidebar-header">
          <img src="/logo.png?v=1" alt="AloIPTV Logo" style={{ width: '32px', height: '32px', borderRadius: '8px' }} />
          <h1>AloIPTV</h1>
        </div>
        
        <div className="search-box" style={{paddingBottom: '8px'}}>
          <Search size={18} />
          <input 
            type="text" 
            placeholder="Search channels..." 
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
          />
        </div>

        <div style={{padding: '0 24px 16px', display: 'flex', flexDirection: 'column', gap: '8px'}}>
          <div style={{display: 'flex', gap: '8px'}}>
            <select 
              value={activeGenre} 
              onChange={(e) => setActiveGenre(e.target.value)}
              style={{
                flex: 1,
                width: '50%',
                background: 'rgba(0, 0, 0, 0.3)',
                border: '1px solid var(--border)',
                borderRadius: '8px',
                padding: '8px 12px',
                color: 'var(--text-primary)',
                outline: 'none',
                cursor: 'pointer'
              }}
            >
              {genres.map((g, i) => (
                <option key={i} value={g} style={{ background: '#18181b', color: '#fafafa' }}>{g}</option>
              ))}
            </select>

            <select 
              value={activeCountry} 
              onChange={(e) => setActiveCountry(e.target.value)}
              style={{
                flex: 1,
                width: '50%',
                background: 'rgba(0, 0, 0, 0.3)',
                border: '1px solid var(--border)',
                borderRadius: '8px',
                padding: '8px 12px',
                color: 'var(--text-primary)',
                outline: 'none',
                cursor: 'pointer'
              }}
            >
              {countries.map((c, i) => (
                <option key={i} value={c} style={{ background: '#18181b', color: '#fafafa' }}>{c}</option>
              ))}
            </select>
          </div>
          <div style={{fontSize: '0.85rem', color: 'var(--text-secondary)'}}>
            Showing {filteredChannels.length} of {channels.length} channels
          </div>
        </div>

        <div className="channel-list">
          {filteredChannels.map((channel, idx) => {
            const originalIndex = channels.findIndex(c => c === channel);
            const isActive = originalIndex === currentChannelIndex;
            return (
              <div 
                key={originalIndex} 
                ref={isActive ? activeChannelRef : null}
                className={`channel-item ${isActive ? 'active' : ''}`}
                onClick={() => setCurrentChannelIndex(originalIndex)}
              >
                <div 
                  className="channel-logo" 
                  style={{ 
                    background: !channel.logo ? `hsl(${Array.from(channel.name).reduce((acc, char) => acc + char.charCodeAt(0), 0) % 360}, 70%, 40%)` : 'rgba(0,0,0,0.4)' 
                  }}
                >
                  {channel.logo ? (
                    <>
                      <img 
                        src={channel.logo} 
                        alt="" 
                        onError={(e) => { 
                          e.target.style.display = 'none';
                          if (e.target.nextSibling) {
                            e.target.nextSibling.style.display = 'inline';
                          }
                          const parent = e.target.parentElement;
                          if (parent) {
                            parent.style.background = `hsl(${Array.from(channel.name).reduce((acc, char) => acc + char.charCodeAt(0), 0) % 360}, 70%, 40%)`;
                          }
                        }} 
                      />
                      <span style={{ display: 'none', fontSize: '24px', fontWeight: 'bold', color: '#fff' }}>
                        {channel.name.charAt(0).toUpperCase()}
                      </span>
                    </>
                  ) : (
                    <span style={{ fontSize: '24px', fontWeight: 'bold', color: '#fff' }}>
                      {channel.name.charAt(0).toUpperCase()}
                    </span>
                  )}
                </div>
                <div className="channel-info">
                  <div className="channel-name">{channel.name}</div>
                  <div className="channel-group">{channel.group}</div>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Main Video Area */}
      <div className="main-content">
        <div 
          className="video-container" 
          ref={containerRef}
          onMouseMove={handleMouseMove}
          onMouseLeave={handleMouseLeave}
          style={{ cursor: showControls ? 'default' : 'none' }}
        >
          <video 
            ref={videoRef} 
            className="video-player"
            onPlay={() => setIsPlaying(true)}
            onPause={() => setIsPlaying(false)}
            onClick={togglePlay}
            onDoubleClick={toggleFullscreen}
          />
          
          {currentChannel && (
            <div className="video-overlay" style={{ opacity: showControls ? 1 : 0, transition: 'opacity 0.3s ease' }}>
              <div className="now-playing">
                {currentChannel.logo && (
                  <img src={currentChannel.logo} alt="logo" onError={(e) => { e.target.style.display = 'none'; }} style={{width: 48, height: 48, borderRadius: 8, objectFit: 'contain', background: 'rgba(0,0,0,0.5)'}} />
                )}
                <div>
                  <h2 className="channel-name" style={{fontSize: '1.5rem'}}>{currentChannel.name}</h2>
                  <div className="channel-group">{currentChannel.group}</div>
                </div>
              </div>
              
              <div className="controls">
                <button className="icon-btn" onClick={playPrev}>
                  <SkipBack size={20} />
                </button>
                <button className="icon-btn" onClick={togglePlay} style={{width: 56, height: 56, flexShrink: 0, background: 'var(--accent)'}}>
                  {isPlaying ? <Pause size={24} /> : <Play size={24} />}
                </button>
                <button className="icon-btn" onClick={playNext}>
                  <SkipForward size={20} />
                </button>
                <div style={{flex: 1}}></div>
                
                <div className="quality-selector" style={{ marginRight: '16px' }}>
                  <select 
                    value={preferredQuality}
                    onChange={(e) => setPreferredQuality(e.target.value)}
                    style={{
                      background: 'rgba(0,0,0,0.5)',
                      color: 'white',
                      border: '1px solid var(--border)',
                      borderRadius: '4px',
                      padding: '6px 8px',
                      outline: 'none',
                      cursor: 'pointer',
                      fontSize: '0.85rem'
                    }}
                  >
                    <option value="auto">Auto</option>
                    <option value="highest">Highest Quality</option>
                    <option value="2160">4K (2160p)</option>
                    <option value="1080">Full HD (1080p)</option>
                    <option value="720">HD (720p)</option>
                    <option value="480">SD (480p)</option>
                    <option value="360">Low (360p)</option>
                  </select>
                </div>

                <div className="volume-control" style={{ display: 'flex', alignItems: 'center', gap: '8px', marginRight: '16px' }}>
                  <button className="icon-btn" onClick={() => setIsMuted(!isMuted)}>
                    {isMuted || volume === 0 ? <VolumeX size={20} /> : <Volume2 size={20} />}
                  </button>
                  <input 
                    type="range" 
                    min="0" 
                    max="1" 
                    step="0.05" 
                    value={isMuted ? 0 : volume} 
                    onChange={(e) => {
                      setVolume(parseFloat(e.target.value));
                      if (parseFloat(e.target.value) > 0 && isMuted) {
                        setIsMuted(false);
                      }
                    }} 
                    style={{ width: '80px', cursor: 'pointer', accentColor: 'var(--accent)' }}
                  />
                </div>
                <button className="icon-btn" onClick={toggleFullscreen}>
                  <Maximize size={20} />
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
