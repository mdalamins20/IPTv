import { create } from 'zustand';
import { persist } from 'zustand/middleware';

export const useStore = create(
  persist(
    (set) => ({
      channels: [],
      filteredChannels: [],
      favorites: [],
      currentChannel: null,
      searchQuery: '',
      activeGenre: 'All',
      activeCountry: 'All',
      isSidebarOpen: false,

      theme: 'dark',

      setChannels: (channels) => set({ channels, filteredChannels: channels }),
      setFilteredChannels: (channels) => set({ filteredChannels: channels }),
      setCurrentChannel: (channel) => set({ currentChannel: channel }),
      setSearchQuery: (query) => set({ searchQuery: query }),
      setActiveGenre: (genre) => set({ activeGenre: genre }),
      setActiveCountry: (country) => set({ activeCountry: country }),
      setSidebarOpen: (isOpen) => set({ isSidebarOpen: isOpen }),
      toggleTheme: () => set((state) => ({ theme: state.theme === 'dark' ? 'light' : 'dark' })),

      toggleFavorite: (channelUrl) =>
        set((state) => {
          const isFav = state.favorites.includes(channelUrl);
          if (isFav) {
            return { favorites: state.favorites.filter((url) => url !== channelUrl) };
          } else {
            return { favorites: [...state.favorites, channelUrl] };
          }
        }),
    }),
    {
      name: 'iptv-pro-storage',
      partialize: (state) => ({ favorites: state.favorites, theme: state.theme }), // Persist theme and favorites
    }
  )
);
