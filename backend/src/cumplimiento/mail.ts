import { config } from "./config";

export interface Correo {
  para: string;
  asunto: string;
  texto: string;
  adjuntos?: { nombre: string; contenido: Buffer }[];
}

export const bandejaMemoria: Correo[] = [];

/** Envío transaccional (DOC-07, EPP-02). Transportes: console (dev), memory (tests), resend (prod). */
export async function enviarCorreo(c: Correo): Promise<void> {
  switch (config.mailTransport) {
    case "memory":
      bandejaMemoria.push(c);
      return;
    case "resend": {
      const res = await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: { Authorization: `Bearer ${config.resendApiKey}`, "Content-Type": "application/json" },
        body: JSON.stringify({
          from: config.mailFrom,
          to: [c.para],
          subject: c.asunto,
          text: c.texto,
          attachments: c.adjuntos?.map((a) => ({ filename: a.nombre, content: a.contenido.toString("base64") })),
        }),
      });
      if (!res.ok) throw new Error(`Fallo el envío de correo: ${res.status}`);
      return;
    }
    default:
      console.info(`[correo] para=${c.para} asunto="${c.asunto}" adjuntos=${c.adjuntos?.length ?? 0}`);
  }
}
