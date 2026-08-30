import React, { useEffect, useRef, useState } from 'react';
import { Play, Pause, Maximize, Volume2, VolumeX, SkipForward, SkipBack, X, ListVideo, Activity, Settings, PictureInPicture, Frame, Hash } from 'lucide-react';
import Hls from 'hls.js';
import { useStore } from '../store/useStore';
import clsx from 'clsx';
import { motion, AnimatePresence } from 'framer-motion';
import { ChannelGrid } from './ChannelGrid';

export const VideoPlayer = () => {
  const { currentChannel, setCurrentChannel, channels, filteredChannels } = useStore();
  const videoRef = useRef(null);
  const containerRef = useRef(null);
  const hlsRef = useRef(null);
  const controlsTimeoutRef = useRef(null);
  const statsIntervalRef = useRef(null);
  const lastTapRef = useRef(0);
  const remoteTimeoutRef = useRef(null);

  const [isPlaying, setIsPlaying] = useState(false);
  const [volume, setVolume] = useState(1);
  const [isMuted, setIsMuted] = useState(false);
  const [showControls, setShowControls] = useState(true);
  const [qualities, setQualities] = useState([]);
  const [currentQuality, setCurrentQuality] = useState('auto');
  const [showChannelsOverlay, setShowChannelsOverlay] = useState(false);
  const [showSettings, setShowSettings] = useState(false);

  // Premium Features State
  const [aspectRatio, setAspectRatio] = useState('contain');
  const [showStats, setShowStats] = useState(false);
  const [stats, setStats] = useState({ resolution: '', bitrate: 0, dropped: 0, fps: 0 });
  const [brightness, setBrightness] = useState(1);
  const [audioTracks, setAudioTracks] = useState([]);
  const [doubleTapOverlay, setDoubleTapOverlay] = useState(null);

  // Virtual Remote State
  const [showRemote, setShowRemote] = useState(false);
  const [remoteInput, setRemoteInput] = useState('');

  // Auto-close channel overlay when channel changes
  useEffect(() => {
    setShowChannelsOverlay(false);
    setShowSettings(false);
  }, [currentChannel?.url]);

  useEffect(() => {
    if (!currentChannel || !videoRef.current) return;
    const video = videoRef.current;
    if (hlsRef.current) hlsRef.current.destroy();
    if (statsIntervalRef.current) clearInterval(statsIntervalRef.current);

    const handleDeadChannel = () => {
      console.warn("Stream failed to load:", currentChannel.name);
      playNext();
    };

    if (Hls.isSupported()) {
      const hls = new Hls({
        enableWorker: true, lowLatencyMode: true,
        liveSyncDurationCount: 2, liveMaxLatencyDurationCount: 4,
        maxLiveSyncPlaybackRate: 1.5, maxBufferLength: 10,
      });
      hlsRef.current = hls;
      hls.loadSource(currentChannel.url);
      hls.attachMedia(video);

      hls.on(Hls.Events.MANIFEST_PARSED, (event, data) => {
        if (data.levels && data.levels.length > 0) {
          setQualities(data.levels);
          applyQuality('auto', data.levels);
        } else { setQualities([]); }
        setAudioTracks(hls.audioTracks || []);
        const playPromise = video.play();
        if (playPromise !== undefined) {
          playPromise.then(() => setIsPlaying(true)).catch(e => {
            if (e.name !== 'AbortError') {
              setIsMuted(true); video.muted = true;
              video.play().then(() => setIsPlaying(true)).catch(err => { if (err.name !== 'AbortError') console.error(err); });
            }
          });
        }
      });

      hls.on(Hls.Events.FRAG_LOADED, (event, data) => {
        const loadingTime = data.frag.stats.loading.end - data.frag.stats.loading.start;
        const bitrate = loadingTime > 0 ? Math.round((data.frag.stats.total * 8) / (loadingTime / 1000)) : 0;
        setStats(prev => ({ ...prev, bitrate: Math.floor(bitrate / 1000) }));
      });

      hls.on(Hls.Events.LEVEL_SWITCHED, (event, data) => {
        const level = hls.levels[data.level];
        if (level) setStats(prev => ({ ...prev, resolution: `${level.width}x${level.height}`, fps: level.frameRate || 0 }));
      });

      hls.on(Hls.Events.ERROR, (event, data) => { if (data.fatal) handleDeadChannel(); });
    } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
      video.src = currentChannel.url;
      video.addEventListener('loadedmetadata', () => {
        video.play().then(() => setIsPlaying(true)).catch(e => {
          if (e.name !== 'AbortError') { setIsMuted(true); video.muted = true; video.play().then(() => setIsPlaying(true)); }
        });
      });
      video.onerror = handleDeadChannel;
    }

    statsIntervalRef.current = setInterval(() => {
      if (videoRef.current?.getVideoPlaybackQuality) {
        setStats(prev => ({ ...prev, dropped: videoRef.current.getVideoPlaybackQuality().droppedVideoFrames || 0 }));
      }
    }, 2000);

    return () => {
      if (hlsRef.current) hlsRef.current.destroy();
      if (statsIntervalRef.current) clearInterval(statsIntervalRef.current);
    };
  }, [currentChannel]);

  const applyQuality = (quality, levels = qualities) => {
    setCurrentQuality(quality);
    if (!hlsRef.current) return;
    if (quality === 'auto') hlsRef.current.currentLevel = -1;
    else if (quality === 'highest') hlsRef.current.currentLevel = levels.length - 1;
    else {
      let targetIndex = 0, targetHeight = parseInt(quality);
      for (let i = levels.length - 1; i >= 0; i--) {
        if (levels[i].height <= targetHeight) { targetIndex = i; break; }
      }
      hlsRef.current.currentLevel = targetIndex;
    }
  };

  const changeAudioTrack = (index) => { if (hlsRef.current) hlsRef.current.audioTrack = parseInt(index); };

  useEffect(() => {
    if (videoRef.current) { videoRef.current.volume = volume; videoRef.current.muted = isMuted; }
  }, [volume, isMuted]);

  const togglePlay = () => {
    if (!videoRef.current) return;
    if (videoRef.current.paused) { videoRef.current.play(); setIsPlaying(true); }
    else { videoRef.current.pause(); setIsPlaying(false); }
  };

  const togglePiP = async () => {
    try {
      if (document.pictureInPictureElement) await document.exitPictureInPicture();
      else if (videoRef.current && document.pictureInPictureEnabled) await videoRef.current.requestPictureInPicture();
    } catch (e) { console.error('PiP Error:', e); }
  };

  const cycleAspectRatio = () => {
    const ratios = ['contain', 'cover', 'fill'];
    setAspectRatio(prev => ratios[(ratios.indexOf(prev) + 1) % ratios.length]);
  };

  const playNext = () => {
    if (!currentChannel) return;
    const list = filteredChannels.length > 0 ? filteredChannels : channels;
    const idx = list.findIndex(c => c.url === currentChannel.url);
    if (idx !== -1) setCurrentChannel(list[(idx + 1) % list.length]);
  };

  const playPrev = () => {
    if (!currentChannel) return;
    const list = filteredChannels.length > 0 ? filteredChannels : channels;
    const idx = list.findIndex(c => c.url === currentChannel.url);
    if (idx !== -1) setCurrentChannel(list[(idx - 1 + list.length) % list.length]);
  };

  const goToChannelNumber = (num) => {
    const list = channels;
    const ch = list.find(c => c.number === parseInt(num));
    if (ch) setCurrentChannel(ch);
    setRemoteInput('');
    setShowRemote(false);
  };

  const handleRemoteKey = (key) => {
    if (key === 'DEL') {
      setRemoteInput(prev => prev.slice(0, -1));
    } else if (key === 'ENTER') {
      if (remoteInput) goToChannelNumber(remoteInput);
    } else {
      setRemoteInput(prev => {
        const next = (prev + key).slice(0, 5);
        return next;
      });
      // Auto-go after 2 seconds of inactivity if 4+ digits
      if (remoteTimeoutRef.current) clearTimeout(remoteTimeoutRef.current);
      remoteTimeoutRef.current = setTimeout(() => {
        setRemoteInput(prev => {
          if (prev) goToChannelNumber(prev);
          return '';
        });
      }, 2000);
    }
  };

  const toggleFullscreen = async () => {
    try {
      if (!document.fullscreenElement && containerRef.current) {
        await containerRef.current.requestFullscreen();
        try { await window.screen?.orientation?.lock('landscape'); } catch {}
      } else if (document.fullscreenElement) {
        window.screen?.orientation?.unlock();
        await document.exitFullscreen();
      }
    } catch (e) { console.error('Fullscreen error:', e); }
  };

  const handleTouchStart = (e) => {
    const touch = e.touches[0];
    if (containerRef.current) {
      containerRef.current.touchStartY = touch.clientY;
      containerRef.current.touchStartX = touch.clientX;
      containerRef.current.startVolume = volume;
      containerRef.current.startBrightness = brightness;
    }
  };

  const handleTouchMove = (e) => {
    if (!containerRef.current?.touchStartY) return;
    const touch = e.touches[0];
    const diffY = containerRef.current.touchStartY - touch.clientY;
    const diffX = Math.abs(touch.clientX - containerRef.current.touchStartX);
    if (diffX > Math.abs(diffY)) return;
    const delta = diffY / window.innerHeight;
    if (touch.clientX < window.innerWidth / 2) {
      setBrightness(Math.max(0.1, Math.min(1, containerRef.current.startBrightness + delta)));
    } else {
      const newVol = Math.max(0, Math.min(1, containerRef.current.startVolume + delta));
      setVolume(newVol);
      if (newVol > 0) setIsMuted(false);
    }
  };

  const handleTouchEnd = (e) => {
    const now = Date.now();
    const touch = e.changedTouches[0];
    if (now - lastTapRef.current < 300) {
      if (touch.clientX < window.innerWidth * 0.3) {
        playPrev(); setDoubleTapOverlay('left'); setTimeout(() => setDoubleTapOverlay(null), 500);
      } else if (touch.clientX > window.innerWidth * 0.7) {
        playNext(); setDoubleTapOverlay('right'); setTimeout(() => setDoubleTapOverlay(null), 500);
      } else { toggleFullscreen(); }
    } else if (Math.abs((containerRef.current?.touchStartY || 0) - touch.clientY) < 20) {
      setShowControls(s => !s);
    }
    lastTapRef.current = now;
    if (containerRef.current) containerRef.current.touchStartY = null;
  };

  const handleMouseMove = () => {
    setShowControls(true);
    if (controlsTimeoutRef.current) clearTimeout(controlsTimeoutRef.current);
    controlsTimeoutRef.current = setTimeout(() => setShowControls(false), 3000);
  };

  useEffect(() => {
    const handleKeyDown = (e) => {
      if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA') return;

      // If remote is open, numeric keys type into it
      if (showRemote) {
        if (e.key >= '0' && e.key <= '9') { handleRemoteKey(e.key); return; }
        if (e.key === 'Enter') { handleRemoteKey('ENTER'); return; }
        if (e.key === 'Backspace') { handleRemoteKey('DEL'); return; }
        if (e.key === 'Escape') { setShowRemote(false); setRemoteInput(''); return; }
        return;
      }

      // If remote is NOT open, digits open it and start typing
      if (e.key >= '0' && e.key <= '9') {
        e.preventDefault();
        setShowRemote(true);
        setRemoteInput(e.key);
        return;
      }

      switch (e.code) {
        case 'Space': e.preventDefault(); togglePlay(); break;
        case 'ArrowRight':
          e.preventDefault(); playNext();
          setDoubleTapOverlay('right'); setTimeout(() => setDoubleTapOverlay(null), 500); break;
        case 'ArrowLeft':
          e.preventDefault(); playPrev();
          setDoubleTapOverlay('left'); setTimeout(() => setDoubleTapOverlay(null), 500); break;
        case 'ArrowUp':
          e.preventDefault();
          setVolume(v => { const nv = Math.min(1, v + 0.1); if (nv > 0) setIsMuted(false); return nv; }); break;
        case 'ArrowDown':
          e.preventDefault(); setVolume(v => Math.max(0, v - 0.1)); break;
        case 'KeyF': e.preventDefault(); toggleFullscreen(); break;
        case 'KeyM': e.preventDefault(); setIsMuted(m => !m); break;
        case 'KeyP': e.preventDefault(); togglePiP(); break;
        case 'KeyS': e.preventDefault(); setShowStats(s => !s); break;
        case 'KeyR': e.preventDefault(); setShowRemote(s => !s); setRemoteInput(''); break;
        default: break;
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    const handleFullscreenChange = () => { if (!document.fullscreenElement) window.screen?.orientation?.unlock(); };
    document.addEventListener('fullscreenchange', handleFullscreenChange);
    return () => {
      window.removeEventListener('keydown', handleKeyDown);
      document.removeEventListener('fullscreenchange', handleFullscreenChange);
    };
  }, [currentChannel, channels, filteredChannels, isPlaying, showRemote, remoteInput]);

  if (!currentChannel) return null;

  const list = filteredChannels.length > 0 ? filteredChannels : channels;
  const totalChannels = channels.length;

  return (
    <div className="w-full h-full flex flex-col bg-black relative z-10 flex-shrink-0 animate-in fade-in duration-500">
      <div
        ref={containerRef}
        onMouseMove={handleMouseMove}
        onMouseLeave={() => setShowControls(false)}
        onTouchStart={handleTouchStart}
        onTouchMove={handleTouchMove}
        onTouchEnd={handleTouchEnd}
        className="relative w-full flex-1 h-full bg-black group overflow-hidden flex flex-col justify-center select-none"
      >
        <video
          ref={videoRef}
          className={clsx(
            "w-full h-full cursor-pointer transition-all duration-300",
            aspectRatio === 'contain' ? 'object-contain' :
            aspectRatio === 'cover' ? 'object-cover' : 'object-fill'
          )}
          onClick={togglePlay}
          onDoubleClick={toggleFullscreen}
          autoPlay playsInline
        />

        {/* Brightness Overlay */}
        <div className="absolute inset-0 bg-black pointer-events-none" style={{ opacity: 1 - brightness }} />

        {/* Double Tap Feedback */}
        <AnimatePresence>
          {doubleTapOverlay === 'left' && (
            <motion.div initial={{ opacity: 0, x: -50 }} animate={{ opacity: 1, x: 0 }} exit={{ opacity: 0 }} className="absolute left-10 top-1/2 -translate-y-1/2 p-6 rounded-full bg-white/10 backdrop-blur-md pointer-events-none z-40">
              <SkipBack size={48} className="text-white" />
            </motion.div>
          )}
          {doubleTapOverlay === 'right' && (
            <motion.div initial={{ opacity: 0, x: 50 }} animate={{ opacity: 1, x: 0 }} exit={{ opacity: 0 }} className="absolute right-10 top-1/2 -translate-y-1/2 p-6 rounded-full bg-white/10 backdrop-blur-md pointer-events-none z-40">
              <SkipForward size={48} className="text-white" />
            </motion.div>
          )}
        </AnimatePresence>

        {/* ===== VIRTUAL REMOTE KEYPAD ===== */}
        <AnimatePresence>
          {showRemote && (
            <motion.div
              initial={{ opacity: 0, scale: 0.85 }}
              animate={{ opacity: 1, scale: 1 }}
              exit={{ opacity: 0, scale: 0.85 }}
              transition={{ type: 'spring', damping: 20, stiffness: 300 }}
              className="absolute inset-0 z-50 flex items-center justify-center"
              style={{ background: 'rgba(0,0,0,0.7)', backdropFilter: 'blur(8px)' }}
            >
              <div className="bg-white/10 backdrop-blur-xl border border-white/20 rounded-3xl p-6 shadow-2xl w-72">
                {/* Header */}
                <div className="flex items-center justify-between mb-4">
                  <div className="flex items-center gap-2">
                    <Hash size={18} className="text-primary" />
                    <span className="text-white font-bold text-sm">Channel Remote</span>
                  </div>
                  <button onClick={() => { setShowRemote(false); setRemoteInput(''); }} className="text-gray-400 hover:text-white">
                    <X size={18} />
                  </button>
                </div>

                {/* Display */}
                <div className="bg-black/50 border border-white/10 rounded-2xl px-4 py-3 mb-4 text-center min-h-[56px] flex items-center justify-center">
                  {remoteInput ? (
                    <span className="text-white font-mono font-bold text-3xl tracking-widest">
                      {remoteInput}
                    </span>
                  ) : (
                    <span className="text-gray-500 text-sm">Type channel number</span>
                  )}
                </div>

                <p className="text-center text-gray-400 text-[10px] mb-4">
                  {totalChannels} channels • Ch #{currentChannel.number || '?'}
                </p>

                {/* Number Pad */}
                <div className="grid grid-cols-3 gap-2">
                  {[1,2,3,4,5,6,7,8,9].map(n => (
                    <motion.button
                      key={n}
                      whileTap={{ scale: 0.9 }}
                      onClick={() => handleRemoteKey(String(n))}
                      className="h-12 rounded-xl bg-white/10 hover:bg-white/20 border border-white/10 text-white font-bold text-lg transition-colors"
                    >
                      {n}
                    </motion.button>
                  ))}
                  <motion.button whileTap={{ scale: 0.9 }} onClick={() => handleRemoteKey('DEL')} className="h-12 rounded-xl bg-red-500/20 hover:bg-red-500/30 border border-red-500/30 text-red-400 font-bold text-sm transition-colors">
                    DEL
                  </motion.button>
                  <motion.button whileTap={{ scale: 0.9 }} onClick={() => handleRemoteKey('0')} className="h-12 rounded-xl bg-white/10 hover:bg-white/20 border border-white/10 text-white font-bold text-lg transition-colors">
                    0
                  </motion.button>
                  <motion.button whileTap={{ scale: 0.9 }} onClick={() => handleRemoteKey('ENTER')} className="h-12 rounded-xl bg-primary hover:bg-primary/80 border border-primary/50 text-white font-bold text-sm transition-colors shadow-[0_0_15px_rgba(59,130,246,0.4)]">
                    GO
                  </motion.button>
                </div>

                <p className="text-center text-gray-500 text-[10px] mt-3">
                  Press <kbd className="bg-white/10 px-1 rounded text-white">R</kbd> to toggle • <kbd className="bg-white/10 px-1 rounded text-white">Esc</kbd> to close
                </p>
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        {/* Stats for Nerds */}
        <AnimatePresence>
          {showStats && (
            <motion.div initial={{ opacity: 0, y: -20 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0 }}
              className="absolute top-24 left-4 p-4 rounded-xl bg-black/80 backdrop-blur-md border border-white/20 text-xs text-white font-mono space-y-1.5 z-40">
              <div className="flex items-center gap-2 text-primary font-bold mb-2"><Activity size={14} /> Stats for nerds</div>
              <div>Resolution: {stats.resolution || 'Auto'}</div>
              <div>Connection Speed: {stats.bitrate} kbps</div>
              <div>Frame Rate: {stats.fps} fps</div>
              <div>Dropped Frames: {stats.dropped}</div>
              <div>Aspect: {aspectRatio}</div>
              <button onClick={() => setShowStats(false)} className="mt-2 text-gray-400 hover:text-white underline">Close</button>
            </motion.div>
          )}
        </AnimatePresence>

        {/* Settings Menu */}
        <AnimatePresence>
          {showSettings && (
            <motion.div initial={{ opacity: 0, scale: 0.95 }} animate={{ opacity: 1, scale: 1 }} exit={{ opacity: 0, scale: 0.95 }}
              className="absolute right-4 bottom-24 p-4 rounded-2xl bg-black/80 backdrop-blur-xl border border-white/20 text-sm text-white shadow-2xl z-40 min-w-[200px]">
              <div className="font-bold mb-3 border-b border-white/10 pb-2 flex items-center justify-between">
                Settings
                <button onClick={() => setShowSettings(false)}><X size={16} className="text-gray-400 hover:text-white" /></button>
              </div>
              {audioTracks.length > 1 && (
                <div className="mb-4">
                  <div className="text-gray-400 text-xs mb-2">Audio Track</div>
                  <select onChange={(e) => changeAudioTrack(e.target.value)} className="w-full bg-white/10 border border-white/10 rounded-lg p-2 outline-none">
                    {audioTracks.map((track, i) => (
                      <option key={i} value={i} className="bg-black text-white">{track.name || `Track ${i+1}`}</option>
                    ))}
                  </select>
                </div>
              )}
              <div>
                <button onClick={() => { setShowStats(!showStats); setShowSettings(false); }}
                  className="w-full text-left p-2 hover:bg-white/10 rounded-lg transition-colors flex items-center justify-between">
                  Stats for nerds <Activity size={14} />
                </button>
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        {/* Channel List Overlay */}
        <AnimatePresence>
          {showChannelsOverlay && (
            <motion.div initial={{ x: '100%' }} animate={{ x: 0 }} exit={{ x: '100%' }}
              transition={{ type: 'spring', damping: 25, stiffness: 200 }}
              className="absolute top-0 right-0 bottom-0 w-full sm:w-[400px] bg-[var(--surface)]/95 backdrop-blur-xl shadow-[-10px_0_30px_rgba(0,0,0,0.5)] z-50 flex flex-col border-l border-white/10">
              <div className="flex items-center justify-between p-4 border-b border-white/10 bg-black/20">
                <h3 className="font-bold text-white text-lg flex items-center gap-2">
                  <ListVideo size={20} className="text-primary" /> All Channels
                </h3>
                <button onClick={() => setShowChannelsOverlay(false)} className="p-2 rounded-full hover:bg-white/10 text-gray-400 hover:text-white transition-colors">
                  <X size={20} />
                </button>
              </div>
              <div className="flex-1 overflow-y-auto pb-4">
                <ChannelGrid isSidebarMode={true} />
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        {/* Controls Overlay */}
        <AnimatePresence>
          {(showControls || !isPlaying) && (
            <motion.div initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.3 }}
              className="absolute inset-0 bg-gradient-to-t from-black/90 via-transparent to-black/60 flex flex-col justify-between p-3 sm:p-6 pointer-events-none">
              {/* Top Bar */}
              <div className="flex items-start justify-between pointer-events-auto">
                <div className="flex items-center gap-4">
                  {currentChannel.logo ? (
                    <img src={currentChannel.logo} className="w-10 h-10 sm:w-12 sm:h-12 rounded-xl bg-white/10 object-contain p-1 sm:p-2 backdrop-blur-sm shadow-glass shrink-0" />
                  ) : (
                    <div className="w-10 h-10 sm:w-12 sm:h-12 rounded-xl bg-primary flex items-center justify-center font-bold text-white text-lg sm:text-xl shadow-glass shrink-0">
                      {currentChannel.name.charAt(0)}
                    </div>
                  )}
                  <div className="min-w-0">
                    <h3 className="font-extrabold text-white text-base sm:text-2xl drop-shadow-premium tracking-tight line-clamp-1">{currentChannel.name}</h3>
                    <div className="flex items-center gap-2 mt-1 sm:mt-2">
                      <span className="flex items-center gap-1 text-[10px] font-bold text-red-400 bg-red-500/20 px-1.5 py-0.5 sm:px-2 sm:py-1 rounded-md sm:rounded-lg border border-red-500/30 uppercase tracking-widest backdrop-blur-md">
                        <span className="w-1.5 h-1.5 sm:w-2 sm:h-2 rounded-full bg-red-500 animate-pulse-slow" /> LIVE
                      </span>
                      {currentChannel.number && (
                        <span className="text-[10px] sm:text-xs font-mono font-bold text-primary bg-primary/20 px-1.5 py-0.5 sm:px-2 sm:py-1 rounded-md sm:rounded-lg border border-primary/30 backdrop-blur-md">
                          #{currentChannel.number}
                        </span>
                      )}
                      <span className="text-[10px] sm:text-xs font-medium text-gray-300 px-1.5 py-0.5 sm:px-2 sm:py-1 bg-white/10 rounded-md sm:rounded-lg backdrop-blur-md line-clamp-1">{currentChannel.group}</span>
                    </div>
                  </div>
                </div>
                <motion.button whileHover={{ scale: 1.1, rotate: 90 }} whileTap={{ scale: 0.9 }}
                  onClick={() => setCurrentChannel(null)}
                  className="p-2 rounded-full bg-black/40 text-white/70 hover:text-white hover:bg-black/60 transition-all shadow-glass backdrop-blur-md">
                  <X size={24} />
                </motion.button>
              </div>

              {/* Bottom Controls */}
              <div className="flex items-center justify-between mt-auto gap-2 pointer-events-auto">
                <div className="flex items-center gap-1 sm:gap-4 shrink-0">
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={playPrev} className="text-white hover:text-primary transition-colors p-1.5 sm:p-2 rounded-full hover:bg-white/10 hidden sm:block">
                    <SkipBack size={20} />
                  </motion.button>
                  <motion.button whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.95 }} onClick={togglePlay}
                    className="w-10 h-10 sm:w-12 sm:h-12 flex items-center justify-center rounded-full bg-primary text-white shadow-[0_0_20px_rgba(59,130,246,0.6)] shrink-0">
                    {isPlaying ? <Pause size={20} /> : <Play size={20} className="ml-1" />}
                  </motion.button>
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={playNext} className="text-white hover:text-primary transition-colors p-1.5 sm:p-2 rounded-full hover:bg-white/10 hidden sm:block">
                    <SkipForward size={20} />
                  </motion.button>

                  {/* Volume */}
                  <div className="hidden sm:flex items-center gap-2 ml-4 bg-black/40 p-2 rounded-xl backdrop-blur-md">
                    <motion.button whileHover={{ scale: 1.1 }} onClick={() => setIsMuted(!isMuted)} className="text-white hover:text-primary transition-colors">
                      {isMuted || volume === 0 ? <VolumeX size={20} /> : <Volume2 size={20} />}
                    </motion.button>
                    <input type="range" min="0" max="1" step="0.05" value={isMuted ? 0 : volume}
                      onChange={(e) => { setVolume(parseFloat(e.target.value)); if (parseFloat(e.target.value) > 0) setIsMuted(false); }}
                      className="w-24 accent-primary cursor-pointer" />
                  </div>
                </div>

                <div className="flex items-center gap-1.5 sm:gap-2 shrink-0">
                  {/* Virtual Remote Button */}
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }}
                    onClick={() => { setShowRemote(s => !s); setRemoteInput(''); }}
                    title="Channel Remote (R)"
                    className={clsx(
                      "p-1.5 sm:p-2 rounded-lg sm:rounded-xl border transition-all backdrop-blur-md flex items-center gap-1",
                      showRemote
                        ? "bg-primary text-white border-primary/50 shadow-[0_0_15px_rgba(59,130,246,0.5)]"
                        : "bg-black/40 text-white hover:text-primary hover:bg-black/60 border-white/10"
                    )}>
                    <Hash size={20} />
                  </motion.button>

                  {/* Aspect Ratio */}
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={cycleAspectRatio} title={`Aspect: ${aspectRatio}`}
                    className="hidden sm:flex p-1.5 sm:p-2 rounded-lg sm:rounded-xl bg-black/40 text-white hover:text-primary hover:bg-black/60 transition-all backdrop-blur-md border border-white/10 items-center justify-center relative group">
                    <Frame size={20} />
                    <span className="absolute -top-8 bg-black/80 px-2 py-1 rounded text-[10px] opacity-0 group-hover:opacity-100 whitespace-nowrap">{aspectRatio}</span>
                  </motion.button>

                  {/* Settings */}
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={() => setShowSettings(!showSettings)}
                    className="p-1.5 sm:p-2 rounded-lg sm:rounded-xl bg-black/40 text-white hover:text-primary hover:bg-black/60 transition-all backdrop-blur-md border border-white/10">
                    <Settings size={20} />
                  </motion.button>

                  {qualities.length > 0 && (
                    <select value={currentQuality} onChange={(e) => applyQuality(e.target.value)}
                      className="hidden md:block bg-black/60 border border-white/20 text-white text-sm font-medium rounded-xl px-4 py-2 outline-none backdrop-blur-md cursor-pointer">
                      <option value="auto">Auto</option>
                      <option value="highest">Highest</option>
                      <option value="1080">1080p</option>
                      <option value="720">720p</option>
                      <option value="480">480p</option>
                    </select>
                  )}

                  {/* PiP */}
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={togglePiP}
                    className="hidden sm:flex p-1.5 sm:p-2 rounded-lg sm:rounded-xl bg-black/40 text-white hover:text-primary hover:bg-black/60 transition-all backdrop-blur-md border border-white/10">
                    <PictureInPicture size={20} />
                  </motion.button>

                  {/* Channels Sidebar */}
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={() => setShowChannelsOverlay(true)}
                    className="p-1.5 sm:p-2 rounded-lg sm:rounded-xl bg-black/40 text-white hover:text-primary hover:bg-black/60 transition-all backdrop-blur-md border border-white/10">
                    <ListVideo size={20} />
                  </motion.button>

                  {/* Fullscreen */}
                  <motion.button whileHover={{ scale: 1.1 }} whileTap={{ scale: 0.9 }} onClick={toggleFullscreen}
                    className="p-1.5 sm:p-2 rounded-lg sm:rounded-xl bg-black/40 text-white hover:text-primary hover:bg-black/60 transition-all backdrop-blur-md border border-white/10">
                    <Maximize size={20} />
                  </motion.button>
                </div>
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </div>
    </div>
  );
};
