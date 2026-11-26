var today = new DateTime(2026, 11, 26, 23, 59, 59);
var state = new WaterState { Total = 400, Goal = 2000, Day = today };
state.Drink(200, today);
if (state.Total != 600) throw new Exception("饮水量累加失败");
state.Drink(100, today.AddSeconds(1));
if (state.Total != 100 || state.Goal != 2000) throw new Exception("跨午夜重置失败");
if (WaterState.Adjust(100, -100) != 100 || WaterState.Adjust(100, 100) != 200) throw new Exception("饮水量边界失败");
Console.WriteLine("饮水量累加、跨午夜重置、目标保留与调整边界均通过");
