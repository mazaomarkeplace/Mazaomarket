import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { NextResponse } from "next/server";

type ProduceView = "marketplace_buy_requests" | "marketplace_listings";
type ProduceCountRow = { id: number; produce_name: string | null };
type MarketplaceProduceDatabase = {
  public: {
    Tables: Record<never, never>;
    Views: {
      marketplace_buy_requests: { Row: ProduceCountRow; Relationships: [] };
      marketplace_listings: { Row: ProduceCountRow; Relationships: [] };
    };
    Functions: Record<never, never>;
    Enums: Record<never, never>;
    CompositeTypes: Record<never, never>;
  };
};

const PAGE_SIZE = 500;
const noStoreHeaders = { "Cache-Control": "no-store" };

async function countProduce(client: SupabaseClient<MarketplaceProduceDatabase>, view: ProduceView) {
  const counts = new Map<string, { name: string; count: number }>();

  for (let offset = 0; ; offset += PAGE_SIZE) {
    const query = view === "marketplace_buy_requests"
      ? client.from("marketplace_buy_requests").select("id, produce_name")
      : client.from("marketplace_listings").select("id, produce_name");
    const { data, error } = await query
      .order("id", { ascending: true })
      .range(offset, offset + PAGE_SIZE - 1);
    if (error) throw error;

    const rows = data ?? [];
    for (const row of rows) {
      const name = typeof row.produce_name === "string"
        ? row.produce_name.trim().replace(/\s+/g, " ") || "Unspecified"
        : "Unspecified";
      const key = name.toLocaleLowerCase("en-US");
      const current = counts.get(key);
      if (current) current.count += 1;
      else counts.set(key, { name, count: 1 });
    }

    if (rows.length < PAGE_SIZE) break;
  }

  const produce = [...counts.values()].sort((left, right) =>
    right.count - left.count || left.name.localeCompare(right.name, "en", { sensitivity: "base" }));
  return {
    total: produce.reduce((sum, item) => sum + item.count, 0),
    produce,
  };
}

export async function GET() {
  try {
    const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
    const publicKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    if (!supabaseUrl || !publicKey) throw new Error("Public Supabase credentials are not configured.");

    const client = createClient<MarketplaceProduceDatabase>(supabaseUrl, publicKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });
    const [buyerRequests, sellerListings] = await Promise.all([
      countProduce(client, "marketplace_buy_requests"),
      countProduce(client, "marketplace_listings"),
    ]);

    return NextResponse.json({ buyerRequests, sellerListings }, { headers: noStoreHeaders });
  } catch (error) {
    console.error("Could not load marketplace produce statistics.", error);
    return NextResponse.json(
      { error: "Could not load market produce statistics." },
      { status: 503, headers: noStoreHeaders },
    );
  }
}
