import React from 'react';
import { PortalShell } from '@/components/PortalShell';

export default function BranchAdminLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return <PortalShell role="BRANCH_ADMIN">{children}</PortalShell>;
}
