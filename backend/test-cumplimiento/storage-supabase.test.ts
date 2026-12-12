import { describe, expect, it } from "vitest";
import { SupabaseStorage } from "@/server/storage";

function falsoSupabase() {
  const objetos = new Map<string, Buffer>();
  const llamadas: { url: string; method: string; headers: Record<string, string> }[] = [];
  const fn = (async (url: string, init: RequestInit = {}) => {
    const method = init.method ?? "GET";
    const headers = init.headers as Record<string, string>;
    llamadas.push({ url, method, headers });
    if (method === "POST") {
      if (objetos.has(url)) return new Response(JSON.stringify({ error: "Duplicate", message: "The resource already exists" }), { status: 400 });
      objetos.set(url, Buffer.from(init.body as Uint8Array));
      return new Response("{}", { status: 200 });
    }
    const o = objetos.get(url);
    return o ? new Response(new Uint8Array(o), { status: 200 }) : new Response("{}", { status: 400 });
  }) as unknown as typeof fetch;
  return { fn, llamadas };
}

describe("almacenamiento en Supabase Storage", () => {
  it("sube al bucket privado con la clave de servicio, lee y nunca sobrescribe", async () => {
    const f = falsoSupabase();
    const s = new SupabaseStorage("https://proyecto.supabase.co", "clave-servicio", "document-manager", f.fn);
    await s.put("empresa/calidad/abc.jpg", Buffer.from("foto"));
    expect(f.llamadas[0].url).toBe("https://proyecto.supabase.co/storage/v1/object/document-manager/empresa/calidad/abc.jpg");
    expect(f.llamadas[0].headers.Authorization).toBe("Bearer clave-servicio");
    expect(f.llamadas[0].headers["x-upsert"]).toBe("false");
    expect((await s.get("empresa/calidad/abc.jpg")).toString()).toBe("foto");
    await expect(s.put("empresa/calidad/abc.jpg", Buffer.from("otra"))).rejects.toMatchObject({ code: "archivo_existente" });
    await expect(s.get("empresa/calidad/no-existe.jpg")).rejects.toMatchObject({ code: "no_encontrado" });
    await expect(s.put("../fuera.jpg", Buffer.from("x"))).rejects.toThrow("clave de almacenamiento inválida");
  });
});
