import { DomainError } from '../errors';

export interface WebpayCreateRequest {
  buyOrder: string;
  sessionId: string;
  amountClp: number;
  returnUrl: string;
}

export interface WebpayCreateResponse {
  token: string;
  checkoutUrl: string;
}

export interface WebpayCommitResult {
  status: 'AUTHORIZED' | 'REJECTED' | 'UNCERTAIN';
  responseCode: number;
  amountClp: number;
  buyOrder: string;
}

export interface WebpayAdapter {
  createTransaction(req: WebpayCreateRequest): Promise<WebpayCreateResponse>;
  commitTransaction(token: string): Promise<WebpayCommitResult>;
  getTransactionStatus(token: string): Promise<WebpayCommitResult>;
}

/**
 * Adaptador oficial HTTP para Webpay Plus Integración (Transbank REST API v1.2).
 * Lee credenciales EXCLUSIVAMENTE desde variables de entorno / Secret Manager
 * (WEBPAY_COMMERCE_CODE, WEBPAY_API_KEY, WEBPAY_BASE_URL) — nunca hardcodeadas.
 */
export class TransbankWebpayPlusAdapter implements WebpayAdapter {
  private readonly commerceCode: string;
  private readonly apiKey: string;
  private readonly baseUrl: string;

  constructor(env: NodeJS.ProcessEnv = process.env) {
    this.commerceCode = env.WEBPAY_COMMERCE_CODE ?? '';
    this.apiKey = env.WEBPAY_API_KEY ?? '';
    this.baseUrl =
      env.WEBPAY_BASE_URL ?? 'https://webpay3gint.transbank.cl';
  }

  private assertConfigured(): void {
    if (!this.commerceCode || !this.apiKey) {
      throw new DomainError(
        'PAYMENT_UNCERTAIN',
        'Credenciales de Webpay Plus integración no configuradas en variables de entorno/Secret Manager.',
      );
    }
  }

  private headers(): Record<string, string> {
    this.assertConfigured();
    return {
      'Tbk-Api-Key-Id': this.commerceCode,
      'Tbk-Api-Key-Secret': this.apiKey,
      'Content-Type': 'application/json',
    };
  }

  async createTransaction(
    req: WebpayCreateRequest,
  ): Promise<WebpayCreateResponse> {
    const res = await fetch(
      `${this.baseUrl}/rswebpaytransaction/api/webpay/v1.2/transactions`,
      {
        method: 'POST',
        headers: this.headers(),
        body: JSON.stringify({
          buy_order: req.buyOrder,
          session_id: req.sessionId,
          amount: req.amountClp,
          return_url: req.returnUrl,
        }),
      },
    );
    if (!res.ok) {
      throw new DomainError(
        'PAYMENT_UNCERTAIN',
        `Webpay create devolvió HTTP ${res.status}.`,
      );
    }
    const json = (await res.json()) as { token: string; url: string };
    return {
      token: json.token,
      checkoutUrl: `${json.url}?token_ws=${encodeURIComponent(json.token)}`,
    };
  }

  async commitTransaction(token: string): Promise<WebpayCommitResult> {
    try {
      const res = await fetch(
        `${this.baseUrl}/rswebpaytransaction/api/webpay/v1.2/transactions/${encodeURIComponent(token)}`,
        {
          method: 'PUT',
          headers: this.headers(),
        },
      );
      if (!res.ok) {
        return this.getTransactionStatus(token);
      }
      const json = (await res.json()) as {
        status?: string;
        response_code?: number;
        amount?: number;
        buy_order?: string;
      };
      return this.mapResponse(json);
    } catch {
      return {
        status: 'UNCERTAIN',
        responseCode: -1,
        amountClp: 0,
        buyOrder: '',
      };
    }
  }

  async getTransactionStatus(token: string): Promise<WebpayCommitResult> {
    try {
      const res = await fetch(
        `${this.baseUrl}/rswebpaytransaction/api/webpay/v1.2/transactions/${encodeURIComponent(token)}`,
        {
          method: 'GET',
          headers: this.headers(),
        },
      );
      if (!res.ok) {
        return {
          status: 'UNCERTAIN',
          responseCode: -1,
          amountClp: 0,
          buyOrder: '',
        };
      }
      const json = (await res.json()) as {
        status?: string;
        response_code?: number;
        amount?: number;
        buy_order?: string;
      };
      return this.mapResponse(json);
    } catch {
      return {
        status: 'UNCERTAIN',
        responseCode: -1,
        amountClp: 0,
        buyOrder: '',
      };
    }
  }

  private mapResponse(json: {
    status?: string;
    response_code?: number;
    amount?: number;
    buy_order?: string;
  }): WebpayCommitResult {
    const code = Number(json.response_code ?? -1);
    const amountClp = Number(json.amount ?? 0);
    const buyOrder = String(json.buy_order ?? '');

    if (json.status === 'AUTHORIZED' && code === 0) {
      return { status: 'AUTHORIZED', responseCode: 0, amountClp, buyOrder };
    }
    if (json.status === 'FAILED' || json.status === 'REJECTED' || code !== 0) {
      return { status: 'REJECTED', responseCode: code, amountClp, buyOrder };
    }
    return { status: 'UNCERTAIN', responseCode: code, amountClp, buyOrder };
  }
}
