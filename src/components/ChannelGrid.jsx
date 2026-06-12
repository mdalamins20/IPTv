import React, { useState, useEffect, useRef, useCallback } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { ChannelCard } from './ChannelCard';
import { useStore } from '../store/useStore';
import { Tv } from 'lucide-react';

const BATCH_SIZE = 40;

export const ChannelGrid = ({ isSidebarMode = false }) => {
  const { channels, filteredChannels, currentChannel, favorites, activeGenre, searchQuery } = useStore();
  const [visibleCount, setVisibleCount] = useState(BATCH_SIZE);
  const observerTarget = useRef(null);

  // Reset visible count when filters change
  useEffect(() => {
    setVisibleCount(BATCH_SIZE);
  }, [searchQuery, activeGenre]);

  let displayChannels = channels;

  // 1. Filter by Category / Favorites
  if (activeGenre === 'Favorites') {
    displayChannels = displayChannels.filter(c => favorites.includes(c.url));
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
      <div className="flex flex-col items-center justify-center h-64 text-textSecondary">
        <Tv size={48} className="mb-4 opacity-20" />
        <p>No channels found in this category.</p>
      </div>
    );
  }

  const visibleChannels = displayChannels.slice(0, visibleCount);

  return (
    <div className={isSidebarMode ? "p-4" : "p-6"}>
      <div className={
        isSidebarMode 
          ? "grid grid-cols-2 gap-3" 
          : "grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6 gap-4"
      }>
        {visibleChannels.map((channel) => (
          <ChannelCard 
            key={channel.url} 
            channel={channel} 
            isActive={currentChannel?.url === channel.url} 
          />
        ))}
      </div>
      
      {/* Intersection Observer Target */}
      {visibleCount < displayChannels.length && (
        <div ref={observerTarget} className="w-full h-20 flex items-center justify-center mt-6">
          <div className="w-6 h-6 border-2 border-primary/30 border-t-primary rounded-full animate-spin" />
        </div>
      )}
    </div>
  );
};
