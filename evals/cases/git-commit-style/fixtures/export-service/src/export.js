const ATTEMPTS = 3;

export async function runExport(client, batches) {
  for (const batch of batches) {
    await withRetry(() => client.send(batch));
  }
}

async function withRetry(send) {
  for (let attempt = 1; ; attempt += 1) {
    try {
      return await send();
    } catch (error) {
      if (error.code !== 'ETIMEDOUT' || attempt === ATTEMPTS) throw error;
    }
  }
}
