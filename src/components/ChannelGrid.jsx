import React, { useState, useEffect, useRef, useCallback } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { ChannelCard } from './ChannelCard';
import { useStore } from '../store/useStore';
import { Tv } from 'lucide-react';

const BATCH_SIZE = 40;

export const ChannelGrid = ({ isSidebarMode = false }) => {
  const { channels, filteredChannels, currentChannel, favorites, activeGenre, setActiveGenre, searchQuery } = useStore();
  const [visibleCount, setVisibleCount] = useState(BATCH_SIZE);
  const observerTarget = useRef(null);

  const genres = ['All', 'Favorites', ...new Set(channels.map(c => c.genre))].filter(Boolean).sort();

  // Reset visible count when filters change
  useEffect(() => {
    setVisibleCount(BATCH_SIZE);
  }, [searchQuery, activeGenre]);

  let displayChannels = channels;

  // 1. Filter by Category / Favorites
  if (activeGenre === 'Favorites') {
    displayChannels = displayChannels.filter(c => favorites.includes(c.url));
  } else if (activeGenre === 'Live TV') {
    // For "Live TV", show all standard channels (exclude Movies and Series VODs)
    displayChannels = displayChannels.filter(c => c.genre !== 'Movies' && c.genre !== 'Series' && !(c.group || '').toLowerCase().includes('vod'));
  } else if (activeGenre === 'Series') {
    // For "Series", try to match series/shows in group or name
    displayChannels = displayChannels.filter(c => 
      c.genre === 'Series' || 
      (c.group || '').toLowerCase().includes('series') || 
      (c.group || '').toLowerCase().includes('shows') || 
      c.name.toLowerCase().includes('series') || 
      c.name.toLowerCase().includes('season')
    );
  } else if (activeGenre !== 'All') {
    displayChannels = displayChannels.filter(c => c.genre === activeGenre || c.group === activeGenre);
  }

  // 2. Filter by Search Query
  if (searchQuery) {
    const lowerQ = searchQuery.toLowerCase();
    displayChannels = displayChannels.filter(c => 
      c.name.toLowerCase().includes(lowerQ) || 
      (c.group && c.group.toLowerCase().includes(lowerQ))
    );
  }

  const handleObserver = useCallback((entries) => {
    const target = entries[0];
    if (target.isIntersecting && visibleCount < displayChannels.length) {
      setVisibleCount(prev => prev + BATCH_SIZE);
    }
  }, [visibleCount, displayChannels.length]);

  useEffect(() => {
    const observer = new IntersectionObserver(handleObserver, { threshold: 0.1 });
    if (observerTarget.current) observer.observe(observerTarget.current);
    return () => observer.disconnect();
  }, [handleObserver]);

  if (displayChannels.length === 0) {
    return (
      <motion.div 
        initial={{ opacity: 0 }} 
        animate={{ opacity: 1 }}
        className="flex flex-col items-center justify-center h-64 text-[var(--text-secondary)]"
      >
        <Tv size={48} className="mb-4 opacity-20" />
        <p className="font-medium">No channels found in this category.</p>
      </motion.div>
    );
  }

  const visibleChannels = displayChannels.slice(0, visibleCount);

  const containerVariants = {
    hidden: { opacity: 0 },
    show: {
      opacity: 1,
      transition: {
        staggerChildren: 0.05
      }
    }
  };

  return (
    <div className={isSidebarMode ? "p-4" : "p-6"}>
      {/* Category Header & Filter */}
      <div className="flex items-center justify-between mb-6">
        <h2 className="text-sm font-bold text-[var(--text-secondary)] uppercase tracking-widest hidden sm:block">
          {activeGenre === 'All' ? 'All Channels' : activeGenre === 'Favorites' ? 'Favorites' : activeGenre}
        </h2>
        {activeGenre !== 'Favorites' && (
          <select 
            value={activeGenre}
            onChange={(e) => setActiveGenre(e.target.value)}
            className="w-full sm:w-auto bg-[var(--surface)] text-[var(--text-primary)] border border-white/10 rounded-xl px-4 py-2 text-sm font-medium focus:outline-none focus:border-primary shadow-glass backdrop-blur-md transition-all appearance-none cursor-pointer"
            style={{
              backgroundImage: `url("data:image/svg+xml;charset=UTF-8,%3csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='white' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3e%3cpolyline points='6 9 12 15 18 9'%3e%3c/polyline%3e%3c/svg%3e")`,
              backgroundRepeat: 'no-repeat',
              backgroundPosition: 'right 1rem center',
              backgroundSize: '1em'
            }}
          >
            <option value="All">All Categories</option>
            {genres.filter(g => g !== 'All' && g !== 'Favorites').map(g => (
              <option key={g} value={g}>{g}</option>
            ))}
          </select>
        )}
      </div>

      <motion.div 
        variants={containerVariants}
        initial="hidden"
        animate="show"
        className={
          isSidebarMode 
            ? "flex flex-col gap-2" 
            : "grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6 2xl:grid-cols-7 gap-4 sm:gap-6"
        }
      >
        {visibleChannels.map((channel) => (
          <ChannelCard 
            key={channel.url} 
            channel={channel} 
            isActive={currentChannel?.url === channel.url} 
            isCompact={isSidebarMode}
          />
        ))}
      </motion.div>
      
      {/* Intersection Observer Target */}
      {visibleCount < displayChannels.length && (
        <div ref={observerTarget} className="w-full h-8 flex items-center justify-center mt-6">
          <div className="w-6 h-6 border-4 border-primary/30 border-t-primary rounded-full animate-spin" />
        </div>
      )}
    </div>
  );
};
