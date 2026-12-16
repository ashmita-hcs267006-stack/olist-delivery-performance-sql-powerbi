# Builds olist.db from data\raw and writes one CSV per query in sql\ to data\results.
# Uses the SQLite engine that ships with Windows (winsqlite3.dll), so nothing to install.
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File scripts\run_analysis.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

Add-Type -ReferencedAssemblies 'Microsoft.VisualBasic' -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.VisualBasic.FileIO;

public static class Db {
    const string L = "winsqlite3.dll";
    [DllImport(L)] static extern int sqlite3_open(byte[] f, out IntPtr db);
    [DllImport(L)] static extern int sqlite3_close(IntPtr db);
    [DllImport(L)] static extern int sqlite3_prepare_v2(IntPtr db, IntPtr sql, int n, out IntPtr st, out IntPtr tail);
    [DllImport(L)] static extern int sqlite3_step(IntPtr st);
    [DllImport(L)] static extern int sqlite3_reset(IntPtr st);
    [DllImport(L)] static extern int sqlite3_finalize(IntPtr st);
    [DllImport(L)] static extern int sqlite3_bind_text(IntPtr st, int i, byte[] v, int n, IntPtr destructor);
    [DllImport(L)] static extern int sqlite3_bind_null(IntPtr st, int i);
    [DllImport(L)] static extern int sqlite3_column_count(IntPtr st);
    [DllImport(L)] static extern IntPtr sqlite3_column_name(IntPtr st, int i);
    [DllImport(L)] static extern IntPtr sqlite3_column_text(IntPtr st, int i);
    [DllImport(L)] static extern IntPtr sqlite3_errmsg(IntPtr db);

    static IntPtr db;

    static byte[] Z(string s) { return Encoding.UTF8.GetBytes(s + "\0"); }
    static string Str(IntPtr p) {
        if (p == IntPtr.Zero) return "";
        int n = 0; while (Marshal.ReadByte(p, n) != 0) n++;
        var b = new byte[n]; Marshal.Copy(p, b, 0, n);
        return Encoding.UTF8.GetString(b);
    }
    static Exception Err() { return new Exception(Str(sqlite3_errmsg(db))); }

    public static void Open(string path) { if (sqlite3_open(Z(path), out db) != 0) throw Err(); }
    public static void Close() { sqlite3_close(db); }

    // Runs every statement in the script; returns the rows of the last one that selects.
    public static List<string[]> Run(string script) {
        var bytes = Z(script);
        var pin = GCHandle.Alloc(bytes, GCHandleType.Pinned);
        var result = new List<string[]>();
        try {
            IntPtr p = pin.AddrOfPinnedObject(), end = IntPtr.Add(p, bytes.Length - 1);
            while (p.ToInt64() < end.ToInt64()) {
                IntPtr st, tail;
                if (sqlite3_prepare_v2(db, p, -1, out st, out tail) != 0) throw Err();
                p = tail;
                if (st == IntPtr.Zero) continue;
                int cols = sqlite3_column_count(st);
                var rows = new List<string[]>();
                if (cols > 0) {
                    var head = new string[cols];
                    for (int i = 0; i < cols; i++) head[i] = Str(sqlite3_column_name(st, i));
                    rows.Add(head);
                }
                int rc;
                while ((rc = sqlite3_step(st)) == 100) {
                    var row = new string[cols];
                    for (int i = 0; i < cols; i++) row[i] = Str(sqlite3_column_text(st, i));
                    rows.Add(row);
                }
                sqlite3_finalize(st);
                if (rc != 101) throw Err();
                if (cols > 0) result = rows;
            }
        } finally { pin.Free(); }
        return result;
    }

    // Loads a CSV into a new table. Empty fields become NULL. Handles quoted line breaks.
    public static int Load(string table, string csv) {
        using (var r = new TextFieldParser(csv, Encoding.UTF8)) {
            r.SetDelimiters(",");
            r.HasFieldsEnclosedInQuotes = true;
            r.TrimWhiteSpace = false;
            var head = r.ReadFields();
            Run("DROP TABLE IF EXISTS " + table + "; CREATE TABLE " + table + " (" + string.Join(",", head) + "); BEGIN;");
            var marks = string.Join(",", new string('?', head.Length).ToCharArray());
            var sql = Marshal.StringToHGlobalAnsi("INSERT INTO " + table + " VALUES (" + marks + ")");
            IntPtr st, tail;
            if (sqlite3_prepare_v2(db, sql, -1, out st, out tail) != 0) throw Err();
            int count = 0;
            while (!r.EndOfData) {
                var f = r.ReadFields();
                for (int i = 0; i < head.Length; i++) {
                    if (f[i].Length == 0) sqlite3_bind_null(st, i + 1);
                    else { var b = Encoding.UTF8.GetBytes(f[i]); sqlite3_bind_text(st, i + 1, b, b.Length, new IntPtr(-1)); }
                }
                if (sqlite3_step(st) != 101) throw Err();
                sqlite3_reset(st);
                count++;
            }
            sqlite3_finalize(st);
            Marshal.FreeHGlobal(sql);
            Run("COMMIT;");
            return count;
        }
    }
}
'@

$tables = [ordered]@{
    orders      = 'olist_orders_dataset'
    order_items = 'olist_order_items_dataset'
    payments    = 'olist_order_payments_dataset'
    reviews     = 'olist_order_reviews_dataset'
    customers   = 'olist_customers_dataset'
    products    = 'olist_products_dataset'
    sellers     = 'olist_sellers_dataset'
    categories  = 'product_category_name_translation'
}

[Db]::Open("$root\data\olist.db")
foreach ($t in $tables.Keys) {
    "{0,-12} {1,7} rows" -f $t, [Db]::Load($t, "$root\data\raw\$($tables[$t]).csv")
}

New-Item -ItemType Directory -Force "$root\data\results" | Out-Null
foreach ($file in Get-ChildItem "$root\sql\*.sql" | Sort-Object Name) {
    $rows = [Db]::Run([IO.File]::ReadAllText($file.FullName))
    if ($rows.Count -eq 0) { continue }
    $lines = foreach ($row in $rows) {
        ($row | ForEach-Object { if ($_ -match '[",\r\n]') { '"' + $_.Replace('"', '""') + '"' } else { $_ } }) -join ','
    }
    [IO.File]::WriteAllLines("$root\data\results\$($file.BaseName).csv", [string[]]$lines)
    "`n== $($file.BaseName)"
    if ($file.BaseName -like '*export*') { "$($rows.Count - 1) rows written" } else { $lines }
}
[Db]::Close()
