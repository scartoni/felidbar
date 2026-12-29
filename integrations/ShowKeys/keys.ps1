# Prints a line for each key of a shortcut: "+Win" when it goes down and "-Win" when it comes up.
# Letters, numbers and other typing without Ctrl, Alt or Win are never printed.
$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;

public static class ShortcutReader
{
    const int WH_KEYBOARD_LL = 13;
    const int WM_KEYDOWN = 0x100;
    const int WM_SYSKEYDOWN = 0x104;
    const uint MAPVK_VK_TO_CHAR = 2;
    const int VK_SHIFT = 0x10, VK_CONTROL = 0x11, VK_MENU = 0x12, VK_LWIN = 0x5B, VK_RWIN = 0x5C;
    const int VK_LSHIFT = 0xA0, VK_RSHIFT = 0xA1, VK_LCONTROL = 0xA2, VK_RCONTROL = 0xA3, VK_LMENU = 0xA4, VK_RMENU = 0xA5;
    // The left Ctrl that Windows adds to AltGr
    const int ALTGR_CONTROL = 0x21D;

    delegate IntPtr HookProc(int code, IntPtr message, IntPtr data);

    [StructLayout(LayoutKind.Sequential)]
    struct MSG
    {
        public IntPtr window;
        public uint message;
        public IntPtr wParam;
        public IntPtr lParam;
        public uint time;
        public int x;
        public int y;
    }

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr GetModuleHandle(string name);
    [DllImport("user32.dll", SetLastError = true)]
    static extern IntPtr SetWindowsHookEx(int type, HookProc proc, IntPtr module, uint thread);
    [DllImport("user32.dll")]
    static extern IntPtr CallNextHookEx(IntPtr hook, int code, IntPtr message, IntPtr data);
    [DllImport("user32.dll")]
    static extern int GetMessage(out MSG message, IntPtr window, uint first, uint last);
    [DllImport("user32.dll")]
    static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern uint MapVirtualKey(uint key, uint type);

    static readonly Dictionary<int, string> modifiers = new Dictionary<int, string>
    {
        { VK_LWIN, "Win" }, { VK_RWIN, "Win" }, { VK_LCONTROL, "Ctrl" }, { VK_RCONTROL, "Ctrl" },
        { VK_LMENU, "Alt" }, { VK_RMENU, "Alt" }, { VK_LSHIFT, "Shift" }, { VK_RSHIFT, "Shift" }
    };

    // Shown on their own too
    static readonly Dictionary<int, string> special = new Dictionary<int, string>
    {
        { 0x13, "Pause" }, { 0x1B, "Esc" }, { 0x21, "Page Up" }, { 0x22, "Page Down" }, { 0x23, "End" },
        { 0x24, "Home" }, { 0x2C, "PrtSc" }, { 0x2D, "Insert" }, { 0x5D, "Menu" }
    };

    // Shown only with Ctrl, Alt or Win, like letters and numbers
    static readonly Dictionary<int, string> typing = new Dictionary<int, string>
    {
        { 0x08, "Backspace" }, { 0x09, "Tab" }, { 0x0D, "Enter" }, { 0x14, "Caps Lock" }, { 0x20, "Space" },
        { 0x25, "Left" }, { 0x26, "Up" }, { 0x27, "Right" }, { 0x28, "Down" }, { 0x2E, "Delete" }
    };

    static readonly TextWriter output = new StreamWriter(Console.OpenStandardOutput()) { AutoFlush = true };
    static readonly HookProc proc = OnKey;
    // The printed keys that are down, with their names
    static readonly Dictionary<int, string> held = new Dictionary<int, string>();

    public static void Run(Process yasb)
    {
        yasb.EnableRaisingEvents = true;
        yasb.Exited += delegate { Environment.Exit(0); };
        if (SetWindowsHookEx(WH_KEYBOARD_LL, proc, GetModuleHandle(null), 0) == IntPtr.Zero)
            throw new Win32Exception();
        // Windows calls OnKey while this waits
        MSG message;
        while (GetMessage(out message, IntPtr.Zero, 0, 0) > 0) { }
    }

    static IntPtr OnKey(int code, IntPtr message, IntPtr data)
    {
        if (code >= 0)
        {
            int key = Marshal.ReadInt32(data);
            int scan = Marshal.ReadInt32(data, 4);
            if (message != (IntPtr)WM_KEYDOWN && message != (IntPtr)WM_SYSKEYDOWN)
                Release(key);
            else if (scan != ALTGR_CONTROL)
                Press(key);
        }
        return CallNextHookEx(IntPtr.Zero, code, message, data);
    }

    static void Press(int key)
    {
        // Windows doesn't report keys that come up on the lock screen
        foreach (int other in new List<int>(held.Keys))
        {
            if (other != key && !IsDown(other))
                Release(other);
        }
        string name = NameToShow(key);
        if (name == null)
            return;
        if (IsDown(VK_SHIFT) && !held.ContainsValue("Shift"))
            Show(IsDown(VK_LSHIFT) ? VK_LSHIFT : VK_RSHIFT, "Shift");
        Show(key, name);
    }

    static void Show(int key, string name)
    {
        held[key] = name;
        output.WriteLine("+" + name);
    }

    static void Release(int key)
    {
        string name;
        if (held.TryGetValue(key, out name))
        {
            held.Remove(key);
            output.WriteLine("-" + name);
        }
    }

    static string NameToShow(int key)
    {
        string name;
        // Left Ctrl and right Alt together are AltGr, which types characters
        bool altGr = IsDown(VK_LCONTROL) && (key == VK_RMENU || IsDown(VK_RMENU));
        if (modifiers.TryGetValue(key, out name))
        {
            if (altGr || (name == "Shift" && held.Count == 0))
                return null;
            return name;
        }
        bool shortcut = IsDown(VK_LWIN) || IsDown(VK_RWIN) || (!altGr && (IsDown(VK_CONTROL) || IsDown(VK_MENU)));
        return SpecialName(key) ?? (shortcut ? TypingName(key) : null);
    }

    static bool IsDown(int key)
    {
        return GetAsyncKeyState(key) < 0;
    }

    static string SpecialName(int key)
    {
        if (key >= 0x70 && key <= 0x87)
            return "F" + (key - 0x6F);
        string name;
        return special.TryGetValue(key, out name) ? name : null;
    }

    static string TypingName(int key)
    {
        string name;
        if (typing.TryGetValue(key, out name))
            return name;
        char letter = (char)MapVirtualKey((uint)key, MAPVK_VK_TO_CHAR);
        return letter > ' ' ? letter.ToString() : null;
    }
}
'@

$parent = (Get-CimInstance Win32_Process -Filter "ProcessId = $PID").ParentProcessId
[ShortcutReader]::Run((Get-Process -Id $parent))
