import { useState, useEffect } from 'react';
import { doc, onSnapshot } from 'firebase/firestore';
import { db } from '../firebase';

export const useSettings = () => {
  const [settings, setSettings] = useState({
    title: 'AloIPTV',
    logoUrl: '/logo.png',
    headerImage: '',
    themeColor: '#09090b',
  });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Fallback to avoid infinite loading screen
    const timer = setTimeout(() => {
      setLoading(false);
    }, 2500);

    const unsub = onSnapshot(doc(db, 'settings', 'general'), (docSnap) => {
      if (docSnap.exists()) {
        setSettings((prev) => ({ ...prev, ...docSnap.data() }));
      }
      setLoading(false);
      clearTimeout(timer);
    }, (error) => {
      console.error("Error fetching settings:", error);
      setLoading(false);
      clearTimeout(timer);
    });

    return () => {
      unsub();
      clearTimeout(timer);
    };
  }, []);

  useEffect(() => {
    document.title = settings.title || 'AloIPTV';
    const themeMeta = document.querySelector('meta[name="theme-color"]');
    if (themeMeta && settings.themeColor) {
      themeMeta.setAttribute('content', settings.themeColor);
    }
  }, [settings.title, settings.themeColor]);

  return { settings, loading };
};
