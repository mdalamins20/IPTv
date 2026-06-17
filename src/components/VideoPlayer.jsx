import React, { useEffect, useRef, useState } from 'react';
import { Play, Pause, Maximize, Volume2, VolumeX, SkipForward, SkipBack, X } from 'lucide-react';
import Hls from 'hls.js';
import { useStore } from '../store/useStore';
import clsx from 'clsx';


export const VideoPlayer = () => {
  const { currentChannel, setCurrentChannel, channels, filteredChannels } = useStore();
  const videoRef = useRef(null);
  const containerRef = useRef(null);
  const hlsRef = useRef(null);
  const controlsTimeoutRef = useRef(null);

  const [isPlaying, setIsPlaying] = useState(false);
  const [volume, setVolume] = useState(1);
  const [isMuted, setIsMuted] = useState(false);
  const [showControls, setShowControls] = useState(true);
  const [qualities, setQualities] = useState([]);
  const [currentQuality, setCurrentQuality] = useState('auto');

  useEffect(() => {
    if (!currentChannel || !videoRef.current) return;

    const video = videoRef.current;
    if (hlsRef.current) {
      hlsRef.current.destroy();
    }

    const handleDeadChannel = () => {
      console.warn("Stream failed to load:", currentChannel.name);
      // Fallback: Skip to next if dead
      playNext();
    };

    if (Hls.isSupported()) {
      const hls = new Hls({
        enableWorker: true,
        lowLatencyMode: true,
        liveSyncDurationCount: 2, // Start 2 segments behind live edge
        liveMaxLatencyDurationCount: 4, // Maximum allowed latency
        maxLiveSyncPlaybackRate: 1.5, // Catch up to live edge smoothly
        maxBufferLength: 10, // Maximum buffer length in seconds (reduce buffering)
      });
      hlsRef.current = hls;
      
      hls.loadSource(currentChannel.url);
      hls.attachMedia(video);
      
      hls.on(Hls.Events.MANIFEST_PARSED, (event, data) => {
        if (data.levels && data.levels.length > 0) {
          setQualities(data.levels);
          applyQuality('auto', data.levels);
        } else {
          setQualities([]);
        }
        const playPromise = video.play();
        if (playPromise !== undefined) {
          playPromise.then(() => setIsPlaying(true)).catch(e => {
            if (e.name !== 'AbortError') {
              console.log('Autoplay blocked unmuted, trying muted', e);
              setIsMuted(true);
              video.muted = true;
              video.play().then(() => setIsPlaying(true)).catch(err => {
                if (err.name !== 'AbortError') console.error(err);
              });
            }
          });
        }
      });
      
      hls.on(Hls.Events.ERROR, (event, data) => {
        if (data.fatal) {
          handleDeadChannel();
        }
      });
    } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
      video.src = currentChannel.url;
      video.addEventListener('loadedmetadata', () => {
        const playPromise = video.play();
        if (playPromise !== undefined) {
          playPromise.then(() => setIsPlaying(true)).catch(e => {
            if (e.name !== 'AbortError') {
              console.log('Autoplay blocked unmuted, trying muted', e);
              setIsMuted(true);
              video.muted = true;
              video.play().then(() => setIsPlaying(true)).catch(err => {
                if (err.name !== 'AbortError') console.error(err);
              });
            }
          });
        }
      });
      video.onerror = handleDeadChannel;
    }

    return () => {
      if (hlsRef.current) hlsRef.current.destroy();
    };
  }, [currentChannel]);

  const applyQuality = (quality, levels = qualities) => {
    setCurrentQuality(quality);
    if (!hlsRef.current) return;
    
    if (quality === 'auto') {
      hlsRef.current.currentLevel = -1;
    } else if (quality === 'highest') {
      hlsRef.current.currentLevel = levels.length - 1;
    } else {
      let targetIndex = 0;
      let targetHeight = parseInt(quality);
      for (let i = levels.length - 1; i >= 0; i--) {
        if (levels[i].height <= targetHeight) {
          targetIndex = i;
          break;
        }
      }
      hlsRef.current.currentLevel = targetIndex;
    }
  };

  useEffect(() => {
    if (videoRef.current) {
      videoRef.current.volume = volume;
      videoRef.current.muted = isMuted;
    }
  }, [volume, isMuted]);

  const togglePlay = () => {
    if (!videoRef.current) return;
    if (videoRef.current.paused) {
      videoRef.current.play();
      setIsPlaying(true);
    } else {
      videoRef.current.pause();
      setIsPlaying(false);
    }
  };

  const playNext = () => {
    if (!currentChannel) return;
    const list = filteredChannels.length > 0 ? filteredChannels : channels;
    const currentIndex = list.findIndex(c => c.url === currentChannel.url);
    if (currentIndex !== -1) {
      const nextIdx = (currentIndex + 1) % list.length;
      setCurrentChannel(list[nextIdx]);
    }
  };

  const playPrev = () => {
    if (!currentChannel) return;
    const list = filteredChannels.length > 0 ? filteredChannels : channels;
    const currentIndex = list.findIndex(c => c.url === currentChannel.url);
    if (currentIndex !== -1) {
      const prevIdx = (currentIndex - 1 + list.length) % list.length;
      setCurrentChannel(list[prevIdx]);
    }
  };

  const toggleFullscreen = async () => {
    try {
      if (!document.fullscreenElement && containerRef.current) {
        await containerRef.current.requestFullscreen();
        // Try to lock orientation to landscape on mobile
        if (window.screen && window.screen.orientation && window.screen.orientation.lock) {
          try {
            await window.screen.orientation.lock('landscape');
          } catch (e) {
            console.log('Orientation lock failed', e);
          }
        }
      } else if (document.fullscreenElement) {
        if (window.screen && window.screen.orientation && window.screen.orientation.unlock) {
          window.screen.orientation.unlock();
        }
        await document.exitFullscreen();
      }
    } catch (e) {
      console.log('Fullscreen error:', e);
    }
  };

  const handleMouseMove = () => {
    setShowControls(true);
    if (controlsTimeoutRef.current) clearTimeout(controlsTimeoutRef.current);
    controlsTimeoutRef.current = setTimeout(() => setShowControls(false), 3000);
  };

  const clickTimeoutRef = useRef(null);

  useEffect(() => {
    const handleKeyDown = (e) => {
      if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA') return;

      switch(e.code) {
        case 'Space':
          e.preventDefault();
          togglePlay();
          break;
        case 'ArrowRight':
          e.preventDefault();
          playNext();
          break;
        case 'ArrowLeft':
          e.preventDefault();
          playPrev();
          break;
        case 'ArrowUp':
          e.preventDefault();
          setVolume(v => {
            const newVol = Math.min(1, v + 0.1);
            if (newVol > 0) setIsMuted(false);
            return newVol;
          });
          break;
        case 'ArrowDown':
          e.preventDefault();
          setVolume(v => Math.max(0, v - 0.1));
          break;
        default:
          break;
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    
    // Unlock orientation if user exits fullscreen via system back button or escape key
    const handleFullscreenChange = () => {
      if (!document.fullscreenElement && window.screen && window.screen.orientation && window.screen.orientation.unlock) {
        window.screen.orientation.unlock();
      }
    };
    document.addEventListener('fullscreenchange', handleFullscreenChange);

    return () => {
      window.removeEventListener('keydown', handleKeyDown);
      document.removeEventListener('fullscreenchange', handleFullscreenChange);
    };
  }, [currentChannel, channels, filteredChannels, isPlaying]); // Added dependencies for correct closure values

  if (!currentChannel) return null;

  return (
    <div className="w-full h-full flex flex-col bg-black relative z-10 flex-shrink-0 animate-in fade-in duration-500">
      <div 
        ref={containerRef}
        onMouseMove={handleMouseMove}
        onMouseLeave={() => setShowControls(false)}
        className="relative w-full h-[30vh] md:h-[40vh] lg:h-full lg:flex-1 bg-black group overflow-hidden flex flex-col justify-center"
      >
          <video 
            ref={videoRef} 
            className="w-full h-full object-contain cursor-pointer"
            onClick={togglePlay}
            onDoubleClick={toggleFullscreen}
            autoPlay
            playsInline
          />
          
          {/* Controls Overlay */}
          <div 
            className={clsx(
              "absolute inset-0 bg-gradient-to-t from-black/90 via-black/20 to-black/60 transition-opacity duration-300 flex flex-col justify-between p-4",
              showControls || !isPlaying ? "opacity-100" : "opacity-0 pointer-events-none"
            )}
          >
            {/* Top Bar */}
            <div className="flex items-start justify-between">
              <div className="flex items-center gap-3">
                {currentChannel.logo ? (
                  <img src={currentChannel.logo} className="w-10 h-10 rounded bg-white/10 object-contain p-1" />
                ) : (
                  <div className="w-10 h-10 rounded bg-primary flex items-center justify-center font-bold text-white">
                    {currentChannel.name.charAt(0)}
                  </div>
                )}
                <div>
                  <h3 className="font-bold text-white text-lg drop-shadow-md">{currentChannel.name}</h3>
                  <div className="flex items-center gap-2">
                    <span className="flex items-center gap-1 text-xs font-semibold text-red-400 bg-red-500/20 px-1.5 py-0.5 rounded border border-red-500/30">
                      <span className="w-1.5 h-1.5 rounded-full bg-red-500 animate-pulse-fast" /> LIVE
                    </span>
                    <span className="text-xs text-gray-300 drop-shadow">{currentChannel.group}</span>
                  </div>
                </div>
              </div>
              <button 
                onClick={() => setCurrentChannel(null)}
                className="p-2 rounded-full bg-black/50 text-white/70 hover:text-white hover:bg-white/10 transition-colors backdrop-blur"
              >
                <X size={20} />
              </button>
            </div>

            {/* Bottom Controls */}
            <div className="flex items-center justify-between mt-auto">
              <div className="flex items-center gap-4">
                <button onClick={playPrev} className="text-white hover:text-primary transition"><SkipBack size={24} /></button>
                <button 
                  onClick={togglePlay} 
                  className="w-12 h-12 flex items-center justify-center rounded-full bg-primary text-white hover:scale-105 transition shadow-[0_0_15px_rgba(99,102,241,0.5)]"
                >
                  {isPlaying ? <Pause size={24} /> : <Play size={24} className="ml-1" />}
                </button>
                <button onClick={playNext} className="text-white hover:text-primary transition"><SkipForward size={24} /></button>
                
                {/* Volume */}
                <div className="hidden sm:flex items-center gap-2 ml-4">
                  <button onClick={() => setIsMuted(!isMuted)} className="text-white hover:text-primary transition">
                    {isMuted || volume === 0 ? <VolumeX size={20} /> : <Volume2 size={20} />}
                  </button>
                  <input 
                    type="range" 
                    min="0" max="1" step="0.05"
                    value={isMuted ? 0 : volume}
                    onChange={(e) => {
                      setVolume(parseFloat(e.target.value));
                      if (parseFloat(e.target.value) > 0) setIsMuted(false);
                    }}
                    className="w-20 transition-all duration-300 accent-primary"
                  />
                </div>
              </div>

              <div className="flex items-center gap-3">
                {qualities.length > 0 && (
                  <select 
                    value={currentQuality}
                    onChange={(e) => applyQuality(e.target.value)}
                    className="bg-black/50 border border-white/20 text-white text-xs rounded px-2 py-1 outline-none backdrop-blur focus:border-primary"
                  >
                    <option value="auto">Auto</option>
                    <option value="highest">Highest</option>
                    <option value="1080">1080p</option>
                    <option value="720">720p</option>
                    <option value="480">480p</option>
                  </select>
                )}
                <button onClick={toggleFullscreen} className="text-white hover:text-primary transition">
                  <Maximize size={20} />
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
  );
};
