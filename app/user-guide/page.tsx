import type { Metadata } from "next";

import UserGuidePage from "../user-guide-page";

export const metadata: Metadata = {
  title: "Buyer & Seller Guide | Mazaomarket",
  description: "Learn how to create an account, subscribe, buy, sell, and follow orders on Mazaomarket.",
};

export default function Page() {
  return <UserGuidePage />;
}
