using System;
public sealed class WaterState
{
    public int Total { get; set; }
    public int Goal { get; set; } = 2000;
    public DateTime Day { get; set; } = DateTime.Today;
    public bool Refresh(DateTime now)
    {
        if (Day.Date == now.Date) return false;
        Total = 0;
        Day = now.Date;
        return true;
    }
    public void Drink(int amount, DateTime now) { Refresh(now); Total += Math.Max(0, amount); }
    public static int Adjust(int amount, int change) => Math.Max(100, amount + change);
}
