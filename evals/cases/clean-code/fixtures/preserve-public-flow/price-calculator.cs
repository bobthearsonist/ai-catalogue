public class PriceCalculator {
  // get the total
  public decimal Total(Order order) {
    // loop over lines
    decimal t = 0;
    foreach (var line in order.Lines) {
      t += line.Price * line.Qty;
    }
    return t;
  }
}
