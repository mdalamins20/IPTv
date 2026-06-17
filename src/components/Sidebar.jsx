import React from 'react';
import { Search, Heart, Tv, Film, Radio, LayoutGrid, X, Sun, Moon } from 'lucide-react';
import { useStore } from '../store/useStore';
import { useSettings } from '../hooks/useSettings';
import clsx from 'clsx';

export const Sidebar = () => {
  const { 
    searchQuery, setSearchQuery, 
    activeGenre, setActiveGenre, 
    activeCountry, setActiveCountry,
    isSidebarOpen, setSidebarOpen,
    channels, theme, toggleTheme
  } = useStore();

  const { settings } = useSettings();

  const genres = ['All', 'Favorites', ...new Set(channels.map(c => c.genre))].filter(Boolean).sort();
  const countries = ['All', ...new Set(channels.map(c => c.country))].filter(Boolean).sort();

  return (
    <>
      {/* Mobile Overlay */}
      {isSidebarOpen && (
        <div 
          className="fixed inset-0 bg-black/60 z-40 md:hidden"
          onClick={() => setSidebarOpen(false)}
        />
      )}

      {/* Sidebar */}
      <aside className={clsx(
        "fixed md:static inset-y-0 left-0 z-50 w-72 glass-panel h-full flex flex-col transition-transform duration-300 md:translate-x-0",
        isSidebarOpen ? "translate-x-0" : "-translate-x-full"
      )}>
        <div className="p-6 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <img src={settings.logoUrl || "/logo.png?v=1"} alt={settings.title || "AloIPTV"} className="w-10 h-10 rounded-xl shadow-[0_0_15px_rgba(99,102,241,0.5)] object-contain bg-white/10" />
            <h1 className="text-xl font-bold bg-gradient-to-r from-primary to-purple-400 bg-clip-text text-transparent">{settings.title || "AloIPTV"}</h1>
          </div>
          <div className="flex items-center gap-2">
            <button onClick={toggleTheme} className="p-2 text-textSecondary hover:text-primary transition-colors">
              {theme === 'dark' ? <Sun size={20} /> : <Moon size={20} />}
            </button>
            <button className="md:hidden text-textSecondary" onClick={() => setSidebarOpen(false)}>
              <X size={24} />
            </button>
          </div>
        </div>

        {/* Dynamic Header Image if set */}
        {settings.headerImage && (
          <div className="px-6 pb-4">
            <img src={settings.headerImage} alt="Header" className="w-full h-24 object-cover rounded-xl shadow-sm border border-white/5" />
          </div>
        )}

        <div className="px-6 mb-6">
          <div className="relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 text-textSecondary" size={18} />
            <input
              type="text"
              placeholder="Search channels..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full bg-card border border-black/10 dark:border-white/10 rounded-xl py-3 pl-10 pr-4 text-sm text-textPrimary placeholder:text-textSecondary focus:outline-none focus:ring-2 focus:ring-primary/50 transition-all shadow-sm dark:shadow-none"
            />
          </div>
        </div>

        <div className="px-6 flex-1 overflow-y-auto space-y-6 pb-20 md:pb-6">
          <div>
            <h2 className="text-xs font-semibold text-textSecondary uppercase tracking-wider mb-3">Categories</h2>
            <div className="space-y-1">
              {genres.map((genre) => (
                <button
                  key={genre}
                  onClick={() => setActiveGenre(genre)}
                  className={clsx(
                    "w-full flex items-center gap-3 px-4 py-2.5 rounded-xl text-sm transition-all duration-200",
                    activeGenre === genre 
                      ? "bg-primary/20 text-primary font-medium border border-primary/30" 
                      : "text-textSecondary hover:bg-black/5 dark:hover:bg-white/5 hover:text-textPrimary"
                  )}
                >
                  {genre === 'Favorites' ? <Heart size={18} className={activeGenre === genre ? "fill-primary" : ""} /> :
                   genre === 'Movies' ? <Film size={18} /> :
                   genre === 'News' ? <Radio size={18} /> :
                   <Tv size={18} />}
                  {genre}
                </button>
              ))}
            </div>
          </div>
        </div>
      </aside>
    </>
  );
};
