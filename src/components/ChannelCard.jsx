import React, { memo, useState, useRef, useEffect } from 'react';
import { Heart, Play } from 'lucide-react';
import { useStore } from '../store/useStore';
import clsx from 'clsx';
import { motion } from 'framer-motion';

// Helper to generate a consistent gradient color based on string
const getGradient = (str) => {
  let hash = 0;
  for (let i = 0; i < str.length; i++) {
    hash = str.charCodeAt(i) + ((hash << 5) - hash);
  }
  const hue = hash % 360;
  return `linear-gradient(135deg, hsl(${hue}, 60%, 20%), hsl(${hue + 40}, 60%, 10%))`;
};

export const ChannelCard = memo(({ channel, isActive, isCompact = false }) => {
  const setCurrentChannel = useStore(state => state.setCurrentChannel);
  const toggleFavorite = useStore(state => state.toggleFavorite);
  const isFav = useStore(state => state.favorites.includes(channel.url));

  const [isHovered, setIsHovered] = useState(false);

  const handlePlay = () => {
    setCurrentChannel(channel);
  };

  const handleFavorite = (e) => {
    e.stopPropagation();
    toggleFavorite(channel.url);
  };

  if (isCompact) {
    return (
      <div
        onClick={handlePlay}
        className={clsx(
          "flex items-center gap-3 p-2 rounded-xl cursor-pointer transition-all duration-300",
          isActive ? "bg-primary/20 border border-primary/50" : "hover:bg-white/10 border border-transparent"
        )}
      >
        <div className="w-12 h-12 rounded-lg bg-black/60 flex-shrink-0 flex items-center justify-center border border-white/10 overflow-hidden shadow-md">
          {channel.logo ? (
            <img src={channel.logo} alt={channel.name} loading="lazy" className="w-full h-full object-contain p-1" onError={(e) => { e.target.style.display = 'none'; }} />
          ) : (
            <span className="font-bold text-white text-lg drop-shadow-md">{channel.name.substring(0, 2).toUpperCase()}</span>
          )}
        </div>
        
        <div className="flex-1 min-w-0 pr-2">
          <h4 className="font-bold text-sm text-white truncate drop-shadow-sm">{channel.name}</h4>
          <p className="text-[10px] text-gray-400 truncate mt-0.5 font-medium">
            {channel.number ? `#${channel.number} • ` : ''}{channel.group || 'Live TV'}
          </p>
        </div>

        {isActive ? (
          <div className="flex items-center gap-1.5 px-2 py-0.5 rounded bg-red-600/90 shadow-sm shrink-0">
            <div className="w-1 h-1 rounded-full bg-white animate-pulse-slow" />
            <span className="text-[9px] font-bold tracking-widest text-white uppercase">Live</span>
          </div>
        ) : (
          <button onClick={handleFavorite} className="p-2 -mr-1 rounded-full hover:bg-white/10 text-gray-400 hover:text-white transition-colors shrink-0">
            <Heart size={14} className={clsx("transition-colors duration-300", isFav ? "fill-red-500 text-red-500" : "")} />
          </button>
        )}
      </div>
    );
  }

  const bgGradient = getGradient(channel.name);

  return (
    <div
      onClick={handlePlay}
      onMouseEnter={() => setIsHovered(true)}
      onMouseLeave={() => setIsHovered(false)}
      style={{ contentVisibility: 'auto', containIntrinsicSize: '200px' }}
      className={clsx(
        "group relative aspect-video rounded-xl overflow-hidden cursor-pointer transition-all duration-300 hover:scale-[1.02] hover:-translate-y-1 active:scale-[0.98]",
        isActive ? "ring-2 ring-primary shadow-[0_0_20px_rgba(59,130,246,0.3)]" : "hover:ring-2 hover:ring-white/20 hover:shadow-2xl"
      )}
    >
      {/* Background (Gradient or blurred logo) */}
      <div 
        className="absolute inset-0 bg-cover bg-center bg-no-repeat opacity-50 transition-transform duration-700 group-hover:scale-110"
        style={{ 
          backgroundImage: channel.logo ? `url(${channel.logo})` : bgGradient,
          filter: channel.logo ? 'blur(6px) brightness(0.6)' : 'none'
        }}
      />
      {!channel.logo && (
        <div className="absolute inset-0" style={{ background: bgGradient }} />
      )}
      
      {/* Bottom Dark Gradient Overlay */}
      <div className="absolute inset-0 bg-gradient-to-t from-black/90 via-black/30 to-transparent pointer-events-none" />

      {/* Channel Number Badge */}
      {channel.number && (
        <div className="absolute top-2 left-2 z-10 px-1.5 py-0.5 rounded bg-black/60 backdrop-blur-sm border border-white/10">
          <span className="text-[9px] font-bold text-gray-300 font-mono">#{channel.number}</span>
        </div>
      )}

      {/* Live Badge */}
      <div className="absolute top-2 left-2 z-10 flex items-center gap-1.5 px-2 py-0.5 rounded bg-red-600/90 backdrop-blur-sm shadow-sm" style={{ top: channel.number ? '26px' : '8px' }}>
        <div className="w-1.5 h-1.5 rounded-full bg-white animate-pulse-slow" />
        <span className="text-[9px] font-bold tracking-widest text-white uppercase">Live</span>
      </div>

      {/* Favorite Button */}
      <button 
        onClick={handleFavorite}
        className="absolute top-2 right-2 z-10 p-1.5 rounded-full bg-black/40 backdrop-blur-md border border-white/10 opacity-0 group-hover:opacity-100 transition-all duration-300 hover:bg-black/80"
      >
        <Heart size={14} className={clsx("transition-colors duration-300", isFav ? "fill-red-500 text-red-500" : "text-white hover:text-red-400")} />
      </button>

      {/* Play Icon Overlay (Center) */}
      <div className="absolute inset-0 flex items-center justify-center opacity-0 group-hover:opacity-100 transition-opacity duration-300">
        <div className="w-12 h-12 rounded-full bg-primary/90 backdrop-blur-sm flex items-center justify-center shadow-[0_0_20px_rgba(59,130,246,0.6)] transform scale-50 group-hover:scale-100 transition-transform duration-300 ease-out">
          <Play size={24} className="text-white fill-white ml-1" />
        </div>
      </div>

      {/* Bottom Info Area */}
      <div className="absolute bottom-0 inset-x-0 p-3 flex items-end gap-3 z-10">
        {/* Logo or Initial */}
        <div className="w-10 h-10 rounded-lg bg-black/60 border border-white/10 flex-shrink-0 overflow-hidden flex items-center justify-center backdrop-blur-md shadow-lg">
          {channel.logo ? (
            <img 
              src={channel.logo} 
              alt={channel.name}
              loading="lazy"
              className="w-full h-full object-contain p-1"
              onError={(e) => {
                e.target.style.display = 'none';
                e.target.nextSibling.style.display = 'flex';
              }}
            />
          ) : null}
          <div 
            className="w-full h-full flex items-center justify-center text-sm font-extrabold text-white"
            style={{ display: channel.logo ? 'none' : 'flex' }}
          >
            {channel.name.substring(0, 2).toUpperCase()}
          </div>
        </div>

        {/* Text */}
        <div className="flex-1 min-w-0 pb-0.5">
          <h3 className="text-sm font-bold text-white truncate drop-shadow-md">
            {channel.name}
          </h3>
          <p className="text-[10px] text-gray-300 truncate mt-0.5 drop-shadow-sm font-medium">
            {channel.group || channel.genre || 'Live TV'}
          </p>
        </div>
      </div>
    </div>
  );
});
