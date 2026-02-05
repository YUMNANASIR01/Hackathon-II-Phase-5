'use client';

import { useState, useRef, useEffect } from 'react';
import { useAuth } from '@/lib/hooks';
import { Send, ChevronDown, Smile, Paperclip, X, MessageCircle, Copy, RotateCcw } from 'lucide-react';

interface Message {
  id: string;
  role: 'user' | 'assistant';
  content: string;
  timestamp: Date;
}

interface ChatWidgetProps {
  isOpen: boolean;
  onClose: () => void;
  onTasksRefresh?: () => Promise<void>;
}

export const ChatWidget: React.FC<ChatWidgetProps> = ({ isOpen, onClose, onTasksRefresh }) => {
  const { user } = useAuth();
  const [messages, setMessages] = useState<Message[]>([]);
  const [inputValue, setInputValue] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const [conversationId, setConversationId] = useState<number | null>(null);
  const [showMenu, setShowMenu] = useState(false);
  const [showEmojiPicker, setShowEmojiPicker] = useState(false);
  const [attachedFile, setAttachedFile] = useState<File | null>(null);
  const messagesEndRef = useRef<null | HTMLDivElement>(null);
  const chatWidgetRef = useRef<HTMLDivElement>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);

  // Function to handle tool calls from chatbot (create, update, delete tasks)
  const handleToolCall = async (toolCall: any) => {
    if (!user) return;

    try {
      // Refresh the task list after any change
      if (onTasksRefresh) {
        await onTasksRefresh();
        console.log('🔄 Tasks refreshed!');
      }
    } catch (error) {
      console.error('❌ Tool call error:', error);
    }
  };

  // Close emoji picker when clicking outside
  useEffect(() => {
    const handleClickOutside = (event: MouseEvent) => {
      if (chatWidgetRef.current && !chatWidgetRef.current.contains(event.target as Node)) {
        setShowEmojiPicker(false);
      }
    };

    document.addEventListener('mousedown', handleClickOutside);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
    };
  }, []);

  // Initialize with welcome message
  useEffect(() => {
    if (isOpen && messages.length === 0) {
      const welcomeMessage: Message = {
        id: 'welcome',
        role: 'assistant',
        content: '👋 Hey there! I am your AI Todo Assistant\n\n✨ I can help you:\n• 📝 Add new tasks\n• 📋 View your tasks\n• ✅ Mark tasks as done\n• 🗑️ Delete tasks\n• 🔍 Find tasks\n\n💬 Just tell me what you need!',
        timestamp: new Date(),
      };
      setMessages([welcomeMessage]);
    }
  }, [isOpen, messages.length]);

  // Scroll to bottom
  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages]);

  // Handle sending message
  const handleSendMessage = async () => {
    if ((!inputValue.trim() && !attachedFile) || isLoading || !user) return;

    let messageContent = inputValue;

    // If there's an attached file, we need to send it as well
    if (attachedFile) {
      // Add file info to the message content
      messageContent = messageContent + ` [File: ${attachedFile.name}]`;
    }

    // Add user message
    const userMessage: Message = {
      id: Date.now().toString(),
      role: 'user',
      content: messageContent,
      timestamp: new Date(),
    };

    setMessages((prev) => [...prev, userMessage]);
    setInputValue('');
    setIsLoading(true);

    try {
      // Call backend API with user ID
      console.log('🔌 Connecting to:', `${process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8000'}/api/${user.id}/chat`);

      const response = await fetch(
        `${process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8000'}/api/${user.id}/chat`,
        {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            conversation_id: conversationId,
            message: messageContent,
          }),
        }
      );

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      const data = await response.json();
      console.log('✅ Response received:', data);

      // Update conversation ID
      if (!conversationId && data.conversation_id) {
        setConversationId(data.conversation_id);
      }

      // Add bot response
      const assistantMessage: Message = {
        id: `assistant-${Date.now()}`,
        role: 'assistant',
        content: data.response || '🤔 Hmm, I didn\'t catch that. Please try again!',
        timestamp: new Date(),
      };

      setMessages((prev) => [...prev, assistantMessage]);

      // Handle any tool calls from the chatbot
      if (data.tool_calls && Array.isArray(data.tool_calls) && data.tool_calls.length > 0) {
        console.log('🔧 Processing tool calls:', data.tool_calls);
        for (const toolCall of data.tool_calls) {
          await handleToolCall(toolCall);
        }
      }
    } catch (error) {
      console.error('❌ Error:', error);
      const errorMessage: Message = {
        id: `error-${Date.now()}`,
        role: 'assistant',
        content: '😞 Sorry, I encountered an error. Please try again or check if the backend is running at http://localhost:8000',
        timestamp: new Date(),
      };
      setMessages((prev) => [...prev, errorMessage]);
    } finally {
      setIsLoading(false);
      // Clear the attached file after sending
      setAttachedFile(null);
    }
  };

  // Handle key press
  const handleKeyPress = (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      handleSendMessage();
    }
  };

  if (!isOpen) return null;

  return (
    <div className="fixed bottom-0 right-0 z-50 flex items-end justify-end p-4 sm:p-6">
      {/* Backdrop */}
      <div
        className="fixed inset-0 bg-black bg-opacity-0 backdrop-blur-0"
        onClick={onClose}
      />

      {/* Chat Widget - Enhanced Design */}
      <div ref={chatWidgetRef} className="relative w-full sm:w-96 h-[550px] bg-gradient-to-br from-white to-slate-50 rounded-3xl shadow-2xl flex flex-col overflow-hidden border-2 border-indigo-100 ">
        {/* Header - Vibrant Gradient */}
        <header className="bg-gradient-to-r from-indigo-600 via-purple-600 to-pink-600 text-white p-5 flex items-center justify-between ">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-xl bg-white bg-opacity-25 flex items-center justify-center text-xl">
              🤖
            </div>
            <div>
              <h2 className="font-bold text-lg">AI Todo Assistant</h2>
              <p className="text-xs text-indigo-100">Always ready to help ✨</p>
            </div>
          </div>

          <div className="flex items-center gap-1">
            {/* Menu */}
            <div className="relative">
              <button
                onClick={() => setShowMenu(!showMenu)}
                className="p-2 hover:bg-white hover:bg-opacity-20 rounded-lg transition-all cursor-pointer active:scale-90"
                aria-label="Menu"
                title="Menu"
              >
                <ChevronDown className="w-5 h-5" />
              </button>

              {showMenu && (
                <div className="absolute right-0 mt-2 w-48 bg-white text-slate-900 rounded-xl shadow-xl z-10 border border-indigo-100 overflow-hidden">
                  <button
                    onClick={() => {
                      setMessages([
                        {
                          id: 'welcome',
                          role: 'assistant',
                          content: '👋 Hey there! I am your AI Todo Assistant\n\n✨ I can help you:\n• 📝 Add new tasks\n• 📋 View your tasks\n• ✅ Mark tasks as done\n• 🗑️ Delete tasks\n• 🔍 Find tasks\n\n💬 Just tell me what you need!',
                          timestamp: new Date(),
                        },
                      ]);
                      setShowMenu(false);
                    }}
                    className="w-full px-4 py-3 text-left hover:bg-indigo-50 transition-colors text-sm font-medium flex items-center gap-2 border-b border-slate-200 cursor-pointer active:bg-indigo-100"
                  >
                    <RotateCcw className="w-4 h-4" /> Clear Chat
                  </button>
                  <button
                    onClick={onClose}
                    className="w-full px-4 py-3 text-left hover:bg-red-50 transition-colors text-sm font-medium flex items-center gap-2 text-red-600 cursor-pointer active:bg-red-100"
                  >
                    <X className="w-4 h-4" /> Close
                  </button>
                </div>
              )}
            </div>

            {/* Close Button */}
            <button
              onClick={onClose}
              className="p-2 hover:bg-white hover:bg-opacity-20 rounded-lg transition-all cursor-pointer active:scale-90"
              aria-label="Close"
              title="Close chat"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </header>

        {/* Messages Container */}
        <div className="flex-1 overflow-y-auto p-4 bg-gradient-to-b from-slate-50 via-white to-indigo-50 space-y-4 scrollbar-thin scrollbar-thumb-indigo-300 scrollbar-track-white">
          {messages.map((message) => (
            <div
              key={message.id}
              className={`flex ${message.role === 'user' ? 'justify-end' : 'justify-start'} animate-in fade-in slide-in-from-bottom-4 duration-300`}
            >
              <div
                className={`flex gap-3 max-w-[85%] ${message.role === 'user' ? 'flex-row-reverse' : 'flex-row'}`}
              >
                {/* Avatar */}
                <div
                  className={`flex-shrink-0 w-8 h-8 rounded-full flex items-center justify-center text-base font-bold shadow-md ${
                    message.role === 'assistant'
                      ? 'bg-gradient-to-br from-indigo-500 to-purple-600 text-white'
                      : 'bg-gradient-to-br from-blue-400 to-cyan-500 text-white'
                  }`}
                >
                  {message.role === 'assistant' ? '🤖' : '👤'}
                </div>

                {/* Message Bubble */}
                <div
                  className={`px-4 py-3 rounded-2xl text-sm leading-relaxed whitespace-pre-wrap break-words ${
                    message.role === 'user'
                      ? 'bg-gradient-to-r from-indigo-600 to-purple-600 text-white rounded-br-none shadow-lg'
                      : 'bg-white text-slate-900 rounded-bl-none shadow-md border border-indigo-100'
                  }`}
                >
                  {message.content}
                </div>
              </div>
            </div>
          ))}

          {/* Loading */}
          {isLoading && (
            <div className="flex justify-start animate-in fade-in">
              <div className="flex gap-3">
                <div className="flex-shrink-0 w-8 h-8 rounded-full bg-gradient-to-br from-indigo-500 to-purple-600 flex items-center justify-center text-base">
                  🤖
                </div>
                <div className="px-4 py-3 rounded-2xl rounded-bl-none bg-white border border-indigo-100 shadow-md">
                  <div className="flex space-x-2">
                    <div className="h-2 w-2 bg-indigo-600 rounded-full animate-bounce"></div>
                    <div
                      className="h-2 w-2 bg-indigo-600 rounded-full animate-bounce"
                      style={{ animationDelay: '0.2s' }}
                    ></div>
                    <div
                      className="h-2 w-2 bg-indigo-600 rounded-full animate-bounce"
                      style={{ animationDelay: '0.4s' }}
                    ></div>
                  </div>
                </div>
              </div>
            </div>
          )}

          <div ref={messagesEndRef} />
        </div>

        {/* Input Area - Enhanced */}
        <div className="bg-white border-t-2 border-indigo-100 p-4 space-y-2">
          <div className="flex gap-2 items-end">
            {/* Attachment Button */}
            <button
              onClick={() => fileInputRef.current?.click()}
              className="p-2 hover:bg-indigo-50 rounded-full transition-all text-indigo-600 hover:text-indigo-700 cursor-pointer active:scale-90"
              title="Attach file"
            >
              <Paperclip className="w-5 h-5" />
            </button>

            {/* File Input */}
            <input
              type="file"
              ref={fileInputRef}
              onChange={(e) => {
                const file = e.target.files?.[0];
                if (file) {
                  setAttachedFile(file);
                  // Add file info to the input field
                  setInputValue(prev => prev + ` [File: ${file.name}]`);
                }
              }}
              className="hidden"
              accept="image/*,.png,.jpg,.jpeg,.gif,.pdf,.doc,.docx,.txt"
            />

            {/* Input */}
            <div className="flex-1 bg-slate-100 rounded-full px-4 py-2 flex items-center gap-2 border-2 border-transparent hover:border-indigo-300 focus-within:border-indigo-500 transition-all">
              <textarea
                value={inputValue}
                onChange={(e) => setInputValue(e.target.value)}
                onKeyPress={handleKeyPress}
                placeholder="📝 Type a message..."
                rows={1}
                className="flex-1 bg-transparent text-slate-900 placeholder-slate-500 focus:outline-none resize-none text-sm font-medium"
                disabled={isLoading}
                style={{ minHeight: '24px', maxHeight: '80px' }}
              />

              {/* Emoji Button */}
              <button
                onClick={() => setShowEmojiPicker(!showEmojiPicker)}
                className="p-1 hover:bg-slate-200 rounded-full transition-all text-indigo-600 cursor-pointer active:scale-90"
                title="Add emoji"
              >
                <Smile className="w-5 h-5" />
              </button>

              {/* Emoji Picker */}
              {showEmojiPicker && (
                <div className="absolute bottom-20 right-12 bg-white rounded-xl shadow-lg border border-gray-200 p-2 z-20 w-64 h-48 overflow-y-auto">
                  <div className="grid grid-cols-8 gap-1">
                    {['😀', '😂', '🥰', '😎', '🤩', '😍', '🤗', '🤔', '😴', '🥳', '😜', '🤪', '😇', '🥺', '😭', '😡', '🤯', '🥶', '🤠', '🥴', '😈', '👻', '👽', '🤖', '👾', '🐶', '🐱', '🐭', '🐹', '🐰', '🦊', '🐻', '🐼', '🐨', '🐯', '🦁', '🐮', '🐷', '🐸', '🐵', '🐔', '🐧', '🐦', '🦆', '🦅', '🦉', '🦇', '🐺', '🐗', '🐴', '🦄', '🐝', '🐛', '🦋', '🐌', '🐞', '🐜', '🦟', '🦗', '🕷', '🦂', '🐢', '🐍', '🦎', '🦖', '🦕', '🐙', '🦑', '🦐', '🦞', '🦀', '🐡', '🐠', '🐟', '🐬', '🐳', '🐋', '🦈', '🐊', '🐅', '🐆', '🦓', '🦍', '🦧', '🐘', '🦛', '🦏', '🐪', '🐫', '🦒', '🦘', '🐃', '🐂', '🐄', '🐎', '🐖', '🐏', '🐑', '🦙', '🐐', '🦌', '🐕', '🐩', '🦮', '🐕‍🦺', '🐈', '🐓', '🦃', '🦚', '🦜', '🦢', '🦩', '🕊', '🐇', '🦝', '🦨', '🦡', '🦫', '🦦', '🦥', '🐁', '🐀', '🐿'].map((emoji) => (
                      <button
                        key={emoji}
                        onClick={() => {
                          setInputValue(prev => prev + emoji);
                          setShowEmojiPicker(false);
                        }}
                        className="text-lg hover:bg-gray-100 rounded p-1 transition-colors"
                        title={emoji}
                      >
                        {emoji}
                      </button>
                    ))}
                  </div>
                </div>
              )}
            </div>

            {/* Send Button */}
            <button
              onClick={handleSendMessage}
              disabled={isLoading || !inputValue.trim()}
              className="p-2.5 bg-gradient-to-r from-indigo-600 to-purple-600 hover:from-indigo-700 hover:to-purple-700 disabled:from-slate-400 disabled:to-slate-500 disabled:opacity-50 disabled:cursor-not-allowed cursor-pointer rounded-full transition-all duration-200 text-white flex-shrink-0 shadow-lg hover:shadow-xl hover:scale-110 active:scale-95"
              aria-label="Send message"
              title="Send (Enter)"
            >
              <Send className="w-5 h-5" />
            </button>
          </div>

          {/* Show attached file */}
          {attachedFile && (
            <div className="flex items-center justify-between bg-indigo-50 rounded-lg p-2 border border-indigo-200">
              <div className="flex items-center gap-2">
                <Paperclip className="w-4 h-4 text-indigo-600" />
                <span className="text-sm text-slate-700 truncate max-w-[200px]">{attachedFile.name}</span>
                <span className="text-xs text-slate-500">({(attachedFile.size / 1024).toFixed(1)} KB)</span>
              </div>
              <button
                onClick={() => setAttachedFile(null)}
                className="text-slate-500 hover:text-red-500 transition-colors"
                title="Remove file"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
          )}

          <p className="text-xs text-slate-500 text-center">Press Enter to send • Shift+Enter for new line</p>
        </div>
      </div>
    </div>
  );
};
