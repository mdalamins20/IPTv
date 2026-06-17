import { useEffect } from 'react';
import { doc, setDoc, addDoc, collection } from 'firebase/firestore';
import { db } from '../firebase';

export const useAnalytics = (currentChannel) => {
  useEffect(() => {
    const trackVisitor = async () => {
      try {
        // Fetch location data
        const res = await fetch('https://ipapi.co/json/');
        const data = await res.json();
        
        const ip = data.ip || 'Unknown';
        const docId = ip.replace(/\./g, '_'); // Firestore doc IDs can't contain certain characters, but . is fine, just replacing to be safe or use raw IP.
        
        const visitorData = {
          ip: ip,
          city: data.city || 'Unknown',
          region: data.region || 'Unknown',
          country: data.country_name || 'Unknown',
          org: data.org || 'Unknown',
          lastActive: new Date().toISOString(),
          currentChannel: currentChannel ? currentChannel.name : 'Browsing Homepage',
        };

        // Save to Firestore 'visitors' collection, using IP as document ID to update existing record
        await setDoc(doc(db, 'visitors', docId), visitorData, { merge: true });
        
        // Save historical event to 'analytics_events'
        if (currentChannel) {
          const eventData = {
            ...visitorData,
            timestamp: new Date().toISOString()
          };
          // Use a document ID based on IP + Date to avoid infinite duplicates but keep history
          const eventDocId = `${docId}_${new Date().toISOString().split('T')[0]}`;
          await setDoc(doc(db, 'analytics_events', eventDocId), eventData, { merge: true });
        }
      } catch (error) {
        console.error("Failed to track visitor", error);
      }
    };

    trackVisitor();
    
    // Update every 5 minutes if still active
    const interval = setInterval(trackVisitor, 5 * 60 * 1000);
    return () => clearInterval(interval);
  }, [currentChannel]);
};
