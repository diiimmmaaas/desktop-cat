enum WindowRate {
  idle(Duration(milliseconds: 1000)),
  settled(Duration(milliseconds: 125)),
  active(Duration(milliseconds: 50)),
  moving(Duration(milliseconds: 33));

  const WindowRate(this.period);

  final Duration period;
}
