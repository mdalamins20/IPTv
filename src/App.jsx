import React, { useEffect } from 'react';
import { BrowserRouter, Routes, Route } from 'react-router-dom';
import { usePlaylists } from './hooks/usePlaylists';
import { useStore } from './store/useStore';
import { Layout } from './components/Layout';
import Admin from './pages/Admin';
import { useSettings } from './hooks/useSettings';
import { useAnalytics } from './hooks/useAnalytics';
import { Tv } from 'lucide-react';

function MainApp() {
  const { data: channelsData, isLoading, error } = usePlaylists();
  const { setChannels, theme, currentChannel } = useStore();
  
  useAnalytics(currentChannel);

  useEffect(() => {
    if (channelsData) {
      setChannels(channelsData);
    }
  }, [channelsData, setChannels]);

  useEffect(() => {
    if (theme === 'dark') {
      document.documentElement.classList.add('dark');
    } else {
      document.documentElement.classList.remove('dark');
    }
  }, [theme]);

  if (isLoading) {
    return (
      <div className="flex flex-col items-center justify-center h-screen bg-[var(--background)] text-[var(--text-primary)]">
        <div className="relative w-32 h-32 mb-16 flex items-center justify-center">
          <div className="absolute inset-0 border-4 border-primary/20 rounded-full"></div>
          <div className="absolute inset-0 border-4 border-primary rounded-full border-t-transparent animate-spin"></div>
          <Tv size={40} className="text-primary animate-pulse-slow" />
        </div>
        <h2 className="text-3xl font-extrabold bg-gradient-to-r from-primary to-accent bg-clip-text text-transparent mb-8 tracking-tight">
          Loading Premium Channels
        </h2>
        <p className="text-[var(--text-secondary)] text-base animate-pulse-slow">Please wait while we prepare your entertainment...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="flex flex-col items-center justify-center min-h-screen bg-background text-red-500 p-6 text-center">
        <div className="w-16 h-16 rounded-full bg-red-500/20 flex items-center justify-center mb-4">
          <span className="text-2xl font-bold">!</span>
        </div>
        <h2 className="text-2xl font-bold mb-2">Failed to Load Channels</h2>
        <p className="text-textSecondary">{error.message}</p>
      </div>
    );
  }

  return <Layout />;
}

export default function App() {
  const { loading } = useSettings();

  useEffect(() => {
    // High Security: Anti-Clone & Anti-Mod
    const handleContextMenu = (e) => e.preventDefault();
    const handleKeyDown = (e) => {
      // Prevent F12, Ctrl+Shift+I, Ctrl+Shift+J, Ctrl+U
      if (
        e.key === 'F12' || 
        (e.ctrlKey && e.shiftKey && (e.key === 'I' || e.key === 'i' || e.key === 'J' || e.key === 'j')) ||
        (e.ctrlKey && (e.key === 'U' || e.key === 'u'))
      ) {
        e.preventDefault();
      }
    };

    document.addEventListener('contextmenu', handleContextMenu);
    document.addEventListener('keydown', handleKeyDown);

    return () => {
      document.removeEventListener('contextmenu', handleContextMenu);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, []);
  
  if (loading) {
    return <div className="bg-black min-h-screen"></div>;
  }

  return (
    <BrowserRouter>
      <Routes>
        <Route path="/admin" element={<Admin />} />
        <Route path="/" element={<MainApp />} />
      </Routes>
    </BrowserRouter>
  );
}

