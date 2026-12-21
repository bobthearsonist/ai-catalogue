async function sendInvoice(inv: Invoice) {
  // get the customer
  const customer = await customers.get(inv.customerId);
  // Gateway returns 503 during deploys, so retry the send up to three times
  for (let attempt = 1; attempt <= 3; attempt++) {
    // send the invoice
    try { return await mailer.send(customer.email, inv); } catch { await sleep(500); }
  }
}
