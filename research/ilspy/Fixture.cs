using System;
public class Counter {
    public delegate int Transform(int x);
    public int Value { get; private set; }
    public Counter(int value) { Value = value; }
    public int Add(int x) { if (x < 0) throw new ArgumentException(); return Value + x; }
    public int Add() { return Add(1); }
    public Transform Scale(int n) { return x => x * n; }
}
