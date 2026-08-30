import React from 'react';
import { Home, Tv, Film, Medal, Settings } from 'lucide-react';
import { useStore } from '../store/useStore';
import clsx from 'clsx';
import { motion } from 'framer-motion';

export const Sidebar = () => {
  const { activeGenre, setActiveGenre } = useStore();

  const navItems = [
    { id: 'All', icon: Home, label: 'Home' },
    { id: 'Live TV', icon: Tv, label: 'Live' },
    { id: 'Movies', icon: Film, label: 'Movies' },
    { id: 'Sports', icon: Medal, label: 'Sports' },
  ];

  return (
    <>
      {/* Mobile Bottom Navigation Bar */}
      <nav className="md:hidden fixed bottom-0 inset-x-0 bg-[var(--surface)]/90 backdrop-blur-xl border-t border-white/10 z-50 px-6 py-2 flex items-center justify-between pb-safe">
        {navItems.map((item) => {
          const Icon = item.icon;
          const isActive = activeGenre === item.id;
          return (
            <button
              key={item.id}
              onClick={() => setActiveGenre(item.id)}
              className={clsx(
                "flex flex-col items-center gap-1 p-2 transition-all relative",
                isActive ? "text-primary" : "text-gray-400 hover:text-white"
              )}
            >
              {isActive && (
                <motion.div layoutId="mobileNavIndicator" className="absolute -top-2 left-1/2 -translate-x-1/2 w-8 h-1 bg-primary rounded-b-md shadow-[0_0_10px_rgba(59,130,246,0.5)]" />
              )}
              <Icon size={20} className={isActive ? "drop-shadow-[0_0_8px_rgba(59,130,246,0.5)]" : ""} />
              <span className="text-[10px] font-medium">{item.label}</span>
            </button>
          );
        })}
      </nav>
    </>
  );
};
