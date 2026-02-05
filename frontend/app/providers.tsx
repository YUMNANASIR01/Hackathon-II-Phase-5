'use client';

import React from 'react';
import { useToastStore } from '@/lib/store';
import { ToastContainer } from '@/components/shared';

export const ToastProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { toasts, removeToast } = useToastStore();

  return (
    <>
      {children}
      <ToastContainer toasts={toasts} onRemove={removeToast} />
    </>
  );
};
