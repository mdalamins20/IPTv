import React from 'react';
import { Sidebar } from './Sidebar';
import { Menu } from 'lucide-react';
import { useStore } from '../store/useStore';
import { ChannelGrid } from './ChannelGrid';
import { VideoPlayer } from './VideoPlayer';

export const Layout = () => {
  const { setSidebarOpen, currentChannel } = useStore();

  return (
    <div className="flex h-screen bg-background overflow-hidden selection:bg-primary/30">
      <Sidebar />
      
      <main className="flex-1 flex flex-col relative min-w-0 overflow-hidden">
        {/* Mobile Header */}
        <header className="md:hidden flex items-center justify-between p-4 glass-panel border-b-0 z-20">
          <div className="flex items-center gap-3">
            <img src="/logo.png?v=1" alt="AloIPTV" className="w-8 h-8 rounded-lg" />
            <h1 className="font-bold text-lg bg-gradient-to-r from-primary to-purple-400 bg-clip-text text-transparent">AloIPTV</h1>
          </div>
          <button 
            onClick={() => setSidebarOpen(true)}
            className="p-2 text-textPrimary hover:text-primary dark:text-textSecondary dark:hover:text-white"
          >
            <Menu size={24} />
          </button>
        </header>

        {currentChannel ? (
          <div className="flex-1 flex flex-col lg:flex-row overflow-hidden">
            {/* Left: Video Player */}
            <div className="w-full lg:flex-1 bg-card dark:bg-black flex flex-col relative border-b lg:border-b-0 border-black/10 dark:border-white/10">
              <VideoPlayer />
            </div>
            
            {/* Right: Channel List Sidebar */}
            <div className="w-full lg:w-[350px] xl:w-[400px] overflow-y-auto border-l border-black/5 dark:border-white/5 bg-card/80 dark:bg-card/30 flex-shrink-0 pb-20 md:pb-0">
              <div className="p-4 border-b border-black/5 dark:border-white/5 sticky top-0 bg-card/90 dark:bg-card/80 backdrop-blur z-10 hidden lg:block">
                <h3 className="font-semibold text-textPrimary">More Channels</h3>
              </div>
              <ChannelGrid isSidebarMode={true} />
            </div>
          </div>
        ) : (
          <div className="flex-1 flex flex-col overflow-hidden">
            <div className="hidden md:block relative w-full h-64 flex-shrink-0 border-b border-black/5 dark:border-white/5 bg-card overflow-hidden">
              <div className="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1616530940355-351fabd9524b?q=80&w=1920&auto=format&fit=crop')] bg-cover bg-center opacity-10 dark:opacity-20" />
              <div className="absolute inset-0 bg-gradient-to-r from-background via-background/80 to-transparent" />
              <div className="absolute inset-0 bg-gradient-to-t from-background to-transparent" />
              
              <div className="relative h-full flex flex-col justify-center px-10">
                <h2 className="text-sm font-bold tracking-widest text-primary uppercase mb-2">Featured Live TV</h2>
                <h1 className="text-4xl lg:text-5xl font-extrabold text-textPrimary dark:text-white mb-4 max-w-2xl leading-tight">
                  Experience Pro Level <br />
                  <span className="text-transparent bg-clip-text bg-gradient-to-r from-primary to-accent">Entertainment</span>
                </h1>
                <p className="text-textSecondary max-w-xl">
                  Watch over 3000+ live TV channels from around the world in HD and 4K quality with our premium streaming platform.
                </p>
              </div>
            </div>

            <div className="flex-1 overflow-y-auto pb-20 md:pb-0 relative">
              <ChannelGrid />
            </div>
          </div>
        )}
      </main>
    </div>
  );
};
