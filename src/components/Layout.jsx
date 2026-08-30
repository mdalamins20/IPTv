import React, { useState, useEffect } from 'react';
import { Sidebar } from './Sidebar';
import { Menu, Search, Settings as SettingsIcon, Play, Plus, X } from 'lucide-react';
import { useStore } from '../store/useStore';
import { ChannelGrid } from './ChannelGrid';
import { VideoPlayer } from './VideoPlayer';
import { SettingsModal } from './SettingsModal';
import { motion, AnimatePresence } from 'framer-motion';

export const Layout = () => {
  const [localSearch, setLocalSearch] = useState('');
  const [isSettingsOpen, setIsSettingsOpen] = useState(false);
  const { setSidebarOpen, currentChannel, activeGenre, setActiveGenre, channels, setCurrentChannel, searchQuery, setSearchQuery } = useStore();

  // Debounce search
  useEffect(() => {
    const handler = setTimeout(() => {
      setSearchQuery(localSearch);
    }, 300);
    return () => clearTimeout(handler);
  }, [localSearch, setSearchQuery]);

  const handleWatchNow = () => {
    if (channels.length > 0) {
      setCurrentChannel(channels[0]);
    }
  };

  const handleMyList = () => {
    setActiveGenre('Favorites');
  };

  return (
    <div className="flex h-screen bg-[var(--background)] overflow-hidden selection:bg-primary/30">
      <AnimatePresence mode="wait">
        {currentChannel ? (
          <motion.div 
            key="player"
            initial={{ opacity: 0, scale: 0.85, y: 40, filter: "blur(10px)" }}
            animate={{ opacity: 1, scale: 1, y: 0, filter: "blur(0px)" }}
            exit={{ opacity: 0, scale: 1.05, filter: "blur(10px)" }}
            transition={{ type: "spring", damping: 25, stiffness: 200, mass: 0.8 }}
            className="fixed inset-0 z-[100] bg-black flex flex-col"
          >
            <VideoPlayer />
          </motion.div>
        ) : (
          <motion.div 
            key="home"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.5 }}
            className="flex w-full h-full"
          >
            <Sidebar />
            <main className="flex-1 flex flex-col relative min-w-0 overflow-y-auto custom-scrollbar pb-[60px] md:pb-0 bg-[var(--background)]">
              
              {/* Desktop Top Navbar */}
              <header className="hidden md:flex items-center justify-between px-10 py-6 absolute top-0 left-0 right-0 z-30 bg-gradient-to-b from-black/80 via-black/40 to-transparent">
                <div className="flex items-center gap-10">
                  <img src="/logo.png" alt="Alo" className="w-12 h-12 lg:w-14 lg:h-14 rounded-full object-cover border-2 border-white/20 shadow-[0_0_15px_rgba(255,255,255,0.1)] bg-black/40 backdrop-blur-sm" onError={(e) => { e.target.style.display='none'; e.target.nextSibling.style.display='block'; }} />
                  <h1 className="hidden font-extrabold text-3xl text-white tracking-tighter">Alo</h1>
                  <nav className="flex items-center gap-8 text-sm font-semibold">
                    {[
                      { id: 'All', label: 'Home' },
                      { id: 'Live TV', label: 'Live TV' },
                      { id: 'Movies', label: 'Movies' },
                      { id: 'Series', label: 'Series' },
                      { id: 'Sports', label: 'Sports' }
                    ].map(item => (
                      <button 
                        key={item.id}
                        onClick={() => setActiveGenre(item.id)}
                        className={activeGenre === item.id ? "text-white border-b-2 border-white pb-1" : "text-gray-300 hover:text-white transition-colors"}
                      >
                        {item.label}
                      </button>
                    ))}
                  </nav>
                </div>
                <div className="flex items-center gap-6 text-gray-300">
                  <div className="relative group flex items-center bg-black/20 border border-white/10 rounded-full px-4 py-2 hover:bg-black/40 focus-within:bg-black/60 transition-colors">
                    <Search size={18} className="text-gray-400 group-focus-within:text-white transition-colors" />
                    <input 
                      type="text" 
                      placeholder="Search channels..." 
                      value={localSearch}
                      onChange={(e) => setLocalSearch(e.target.value)}
                      className="bg-transparent border-none outline-none text-sm text-white ml-2 w-32 focus:w-48 transition-all" 
                    />
                  </div>
                  <button onClick={() => setIsSettingsOpen(true)} className="p-2 -mr-2 rounded-full hover:bg-white/10 transition-colors">
                    <SettingsIcon size={20} className="cursor-pointer text-gray-300 hover:text-white transition-colors" />
                  </button>
                </div>
              </header>

              {/* Mobile Header */}
              <header className="md:hidden flex items-center justify-between px-6 py-4 absolute top-0 inset-x-0 z-30 bg-gradient-to-b from-black/80 to-transparent">
                <div>
                  <img src="/logo.png" alt="Alo" className="w-10 h-10 rounded-full object-cover border-2 border-white/20 shadow-md bg-black/40 backdrop-blur-sm" onError={(e) => { e.target.style.display='none'; e.target.nextSibling.style.display='block'; }} />
                  <h1 className="hidden font-extrabold text-2xl text-white tracking-tighter">Alo</h1>
                </div>
                <div className="flex items-center gap-3 text-gray-300">
                  <div className="relative group flex items-center bg-black/40 border border-white/10 rounded-full px-3 py-1.5 focus-within:bg-black/60 transition-colors">
                    <Search size={16} className="text-gray-400 group-focus-within:text-white transition-colors shrink-0" />
                    <input 
                      type="text" 
                      placeholder="Search..." 
                      value={localSearch}
                      onChange={(e) => setLocalSearch(e.target.value)}
                      className="bg-transparent border-none outline-none text-xs text-white ml-2 w-20 focus:w-32 transition-all placeholder:text-gray-500" 
                    />
                  </div>
                  <button onClick={() => setIsSettingsOpen(true)} className="p-1.5 -mr-1.5 rounded-full hover:bg-white/10 transition-colors">
                    <SettingsIcon size={18} className="cursor-pointer text-gray-300 hover:text-white transition-colors" />
                  </button>
                </div>
              </header>

              {/* Hero Sections (Hide when searching) */}
              {!localSearch && !searchQuery && (
                <>
                  {/* Desktop Hero Section */}
                  <div className="hidden md:flex relative w-full h-[65vh] min-h-[500px] flex-shrink-0 bg-black overflow-hidden">
                    <div className="absolute inset-0 z-0 opacity-50 mix-blend-screen pointer-events-none">
                      <iframe 
                        src="https://www.youtube.com/embed/f17J3AXVK5w?autoplay=1&mute=1&loop=1&controls=0&showinfo=0&rel=0&playlist=f17J3AXVK5w"
                        className="absolute top-1/2 left-1/2 w-[150vw] h-[150vh] -translate-x-1/2 -translate-y-1/2"
                        frameBorder="0"
                        allow="autoplay; encrypted-media"
                        allowFullScreen
                      ></iframe>
                    </div>
                    <div className="absolute inset-0 bg-gradient-to-r from-black via-black/60 to-transparent z-10" />
                    <div className="absolute inset-0 bg-gradient-to-t from-[var(--background)] via-[var(--background)]/40 to-transparent opacity-100 z-10" />
                    
                    <div className="relative z-20 h-full flex flex-col justify-center px-16 pb-12 w-full max-w-4xl pt-28">
                      <motion.div 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.2, duration: 0.5 }}
                        className="inline-block px-3 py-1 bg-red-600/90 backdrop-blur-md rounded-full border border-white/10 mb-4 w-max flex items-center gap-2"
                      >
                        <div className="w-2 h-2 rounded-full bg-white animate-pulse-slow" />
                        <span className="text-xs font-bold tracking-widest text-white uppercase">Live Event</span>
                      </motion.div>
                      <motion.h1 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.3, duration: 0.5 }}
                        className="text-5xl lg:text-7xl font-extrabold text-white mb-4 leading-tight tracking-tighter"
                      >
                        Unlimited Entertainment
                      </motion.h1>
                      <motion.p 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.4, duration: 0.5 }}
                        className="text-gray-300 max-w-xl text-lg leading-relaxed font-medium mb-8"
                      >
                        Stream thousands of live TV channels, premium sports, and exclusive movies in HD quality. Experience the ultimate television platform.
                      </motion.p>
                      
                      <motion.div 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.5, duration: 0.5 }}
                        className="flex items-center gap-4"
                      >
                        <button onClick={handleWatchNow} className="flex items-center gap-2 px-8 py-3.5 bg-white text-black hover:bg-gray-200 transition-colors rounded-lg font-bold text-lg shadow-[0_0_20px_rgba(255,255,255,0.3)]">
                          <Play size={20} className="fill-black" /> Watch Now
                        </button>
                        <button onClick={handleMyList} className="flex items-center gap-2 px-8 py-3.5 bg-black/40 border border-white/20 text-white hover:bg-white/10 transition-colors rounded-lg font-bold text-lg backdrop-blur-md">
                          <Plus size={20} /> My List
                        </button>
                      </motion.div>
                    </div>
                  </div>

                  {/* Mobile Hero Section */}
                  <div className="md:hidden relative w-full h-[70vh] flex-shrink-0 bg-black overflow-hidden rounded-b-3xl shadow-2xl">
                    <div className="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1536440136628-849c177e76a1?q=80&w=800&auto=format&fit=crop')] bg-cover bg-center opacity-80" />
                    <div className="absolute inset-0 bg-gradient-to-t from-[var(--background)] via-[var(--background)]/80 to-transparent" />
                    
                    <div className="relative h-full flex flex-col justify-center items-center px-6 pb-12 text-center pt-24">
                      <motion.div 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.2, duration: 0.5 }}
                        className="inline-block px-3 py-1 bg-red-600/90 backdrop-blur-md rounded-full border border-white/10 mb-4 flex items-center gap-2"
                      >
                        <div className="w-1.5 h-1.5 rounded-full bg-white animate-pulse-slow" />
                        <span className="text-[10px] font-bold tracking-widest text-white uppercase">Live Now</span>
                      </motion.div>
                      <motion.h1 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.3, duration: 0.5 }}
                        className="text-4xl font-extrabold text-white mb-2 leading-tight tracking-tighter"
                      >
                        Premium Live TV
                      </motion.h1>
                      <motion.p 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.4, duration: 0.5 }}
                        className="text-gray-300 text-sm font-medium mb-6"
                      >
                        Watch anywhere, anytime on Alo.
                      </motion.p>
                      
                      <motion.div 
                        initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ delay: 0.5, duration: 0.5 }}
                        className="w-full max-w-sm"
                      >
                        <button onClick={handleWatchNow} className="w-full flex items-center justify-center gap-2 px-6 py-4 bg-gradient-to-r from-cyan-400 to-blue-500 text-white transition-colors rounded-xl font-bold text-lg shadow-[0_0_20px_rgba(56,189,248,0.5)]">
                          <Play size={20} className="fill-white" /> Watch Now
                        </button>
                      </motion.div>
                    </div>
                  </div>
                </>
              )}

              <div className={(localSearch || searchQuery) ? "flex-1 px-4 md:px-12 pb-8 md:pb-12 pt-24" : "flex-1 px-4 md:px-12 pb-8 md:pb-12 pt-6"}>
                <ChannelGrid />
              </div>
            </main>
          </motion.div>
        )}
      </AnimatePresence>

      <SettingsModal isOpen={isSettingsOpen} onClose={() => setIsSettingsOpen(false)} />
    </div>
  );
};
