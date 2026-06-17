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
      <div className="flex flex-col items-center justify-center min-h-screen bg-background text-textPrimary">
        <div className="relative w-24 h-24 mb-8">
          <div className="absolute inset-0 border-4 border-primary/20 rounded-full"></div>
          <div className="absolute inset-0 border-4 border-primary rounded-full border-t-transparent animate-spin"></div>
          <Tv size={32} className="absolute inset-0 m-auto text-primary animate-pulse" />
        </div>
        <h2 className="text-2xl font-bold bg-gradient-to-r from-primary to-accent bg-clip-text text-transparent mb-2">
          Loading Premium Channels...
        </h2>
        <p className="text-textSecondary text-sm">Please wait while we prepare your entertainment</p>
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

