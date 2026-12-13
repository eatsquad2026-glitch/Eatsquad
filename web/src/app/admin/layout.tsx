import React from 'react';
import { PortalShell } from '@/components/PortalShell';

export default function MainAdminLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return <PortalShell role="MAIN_ADMIN">{children}</PortalShell>;
}
