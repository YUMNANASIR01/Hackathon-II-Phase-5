'use client';

import Link from 'next/link';
import { MessageCircle } from 'lucide-react';

export const FloatingChatButton: React.FC = () => {
  return (
    <Link
      href="/chat"
      className="fixed bottom-8 right-8 w-14 h-14
       rounded-full bg-gradient-to-br from-purple-600 to-purple-700 hover:from-purple-500 hover:to-purple-600 shadow-lg hover:shadow-xl flex items-center justify-center text-white transition-all duration-300 transform hover:scale-110 active:scale-95 z-50"
      aria-label="Open AI Chat"
      title="AI Chat Assistant"
    >
      <MessageCircle className="w-6 h-6" />
    </Link>
  );
};
