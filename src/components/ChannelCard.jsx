import React, { memo } from 'react';
import { Heart, Play } from 'lucide-react';
import { useStore } from '../store/useStore';
import clsx from 'clsx';

export const ChannelCard = memo(({ channel, isActive }) => {
  const setCurrentChannel = useStore(state => state.setCurrentChannel);
  const toggleFavorite = useStore(state => state.toggleFavorite);
  const isFav = useStore(state => state.favorites.includes(channel.url));

  const handlePlay = () => {
    setCurrentChannel(channel);
  };

  const handleFavorite = (e) => {
    e.stopPropagation();
    toggleFavorite(channel.url);
  };

  const hue = Array.from(channel.name).reduce((acc, char) => acc + char.charCodeAt(0), 0) % 360;

  return (
    <div
      onClick={handlePlay}
      className={clsx(
        "group relative rounded-2xl overflow-hidden cursor-pointer transition-all duration-300 hover:-translate-y-1 hover:shadow-lg",
        "border bg-card/80 backdrop-blur-md shadow-sm dark:shadow-none",
        isActive 
          ? "bg-primary/10 dark:bg-primary/20 border-primary shadow-[0_0_20px_rgba(99,102,241,0.3)]" 
          : "border-black/5 dark:border-white/5 hover:border-black/20 dark:hover:border-white/20 hover:bg-card"
      )}
    >
      {/* Live Badge */}
      <div className="absolute top-3 left-3 z-10 flex items-center gap-1.5 px-2 py-1 rounded-md bg-black/60 backdrop-blur-sm border border-white/10">
        <div className="w-2 h-2 rounded-full bg-red-500 animate-pulse-fast" />
        <span className="text-[10px] font-bold tracking-wider text-white uppercase">Live</span>
      </div>

      {/* Favorite Button */}
      <button 
        onClick={handleFavorite}
        className="absolute top-3 right-3 z-10 p-2 rounded-full bg-black/40 backdrop-blur-sm border border-white/10 opacity-0 group-hover:opacity-100 transition-opacity hover:bg-black/60"
      >
        <Heart size={16} className={clsx("transition-colors", isFav ? "fill-red-500 text-red-500" : "text-white")} />
      </button>

      {/* Thumbnail Area */}
      <div className="relative aspect-video w-full bg-black/5 dark:bg-black/50 overflow-hidden flex items-center justify-center">
        {channel.logo ? (
          <img 
            src={channel.logo} 
            alt={channel.name}
            className="w-1/2 h-1/2 object-contain filter drop-shadow-lg transition-transform duration-500 group-hover:scale-110"
            onError={(e) => {
              e.target.style.display = 'none';
              e.target.nextSibling.style.display = 'block';
            }}
          />
        ) : null}
        
        {/* Fallback Initial */}
        <div 
          className="text-4xl font-bold text-textPrimary dark:text-white drop-shadow-md"
          style={{ display: channel.logo ? 'none' : 'block' }}
        >
          {channel.name.charAt(0).toUpperCase()}
        </div>

        {/* Hover Play Overlay */}
        <div className="absolute inset-0 bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center backdrop-blur-[2px]">
          <div className="w-12 h-12 rounded-full bg-primary flex items-center justify-center shadow-[0_0_15px_rgba(99,102,241,0.6)]">
            <Play size={24} className="text-white fill-white ml-1" />
          </div>
        </div>
      </div>

      {/* Info Area */}
      <div className="p-4">
        <h3 className="text-sm font-semibold text-textPrimary truncate" title={channel.name}>
          {channel.name}
        </h3>
        <div className="flex items-center gap-2 mt-1.5">
          <span className="text-xs text-textSecondary px-2 py-0.5 rounded bg-black/5 dark:bg-white/5 border border-black/5 dark:border-white/5 truncate">
            {channel.group || channel.genre}
          </span>
        </div>
      </div>
    </div>
  );
});
