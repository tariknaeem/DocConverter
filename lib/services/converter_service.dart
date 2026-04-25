import 'dart:io';
import 'dart:convert';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path/path.dart' as p;

enum DocFormat { pdf, txt, csv, html, markdown }

extension DocFormatExt on DocFormat {
  String get extension => switch (this) {
    DocFormat.pdf => '.pdf',
    DocFormat.txt => '.txt',
    DocFormat.csv => '.csv',
    DocFormat.html => '.html',
    DocFormat.markdown => '.md',
  };

  String get label => switch (this) {
    DocFormat.pdf => 'PDF',
    DocFormat.txt => 'Plain Text',
    DocFormat.csv => 'CSV',
    DocFormat.html => 'HTML',
    DocFormat.markdown => 'Markdown',
  };
}

class ConverterService {
  static Future<String> convert({
    required File inputFile,
    required DocFormat fromFormat,
    required DocFormat toFormat,
    required String outputDir,
  }) async {
    final content = await _readContent(inputFile, fromFormat);
    final baseName = p.basenameWithoutExtension(inputFile.path);
    final outputPath = p.join(outputDir, '$baseName${toFormat.extension}');

    switch (toFormat) {
      case DocFormat.pdf:
        await _writePdf(content, outputPath);
      case DocFormat.txt:
        await File(outputPath).writeAsString(_toPlainText(content, fromFormat));
      case DocFormat.csv:
        await File(outputPath).writeAsString(_toCsv(content, fromFormat));
      case DocFormat.html:
        await File(outputPath).writeAsString(_toHtml(content, fromFormat, baseName));
      case DocFormat.markdown:
        await File(outputPath).writeAsString(_toMarkdown(content, fromFormat));
    }

    return outputPath;
  }

  static Future<String> _readContent(File file, DocFormat format) async {
    if (format == DocFormat.pdf) {
      return 'PDF content extraction requires reading the PDF bytes.\n'
             'For text-based conversions, please use a text-based input format.';
    }
    return await file.readAsString();
  }

  static Future<void> _writePdf(String content, String outputPath) async {
    final pdf = pw.Document();
    final lines = content.split('\n');
    const linesPerPage = 45;

    for (var i = 0; i < lines.length; i += linesPerPage) {
      final pageLines = lines.sublist(i, (i + linesPerPage).clamp(0, lines.length));
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: pageLines.map((line) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(line, style: const pw.TextStyle(fontSize: 10)),
            )).toList(),
          ),
        ),
      );
    }

    final file = File(outputPath);
    await file.writeAsBytes(await pdf.save());
  }

  static String _toPlainText(String content, DocFormat from) {
    switch (from) {
      case DocFormat.html:
        return content
            .replaceAll(RegExp(r'<br\s*/?>'), '\n')
            .replaceAll(RegExp(r'<[^>]*>'), '')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&nbsp;', ' ')
            .trim();
      case DocFormat.markdown:
        return content
            .replaceAll(RegExp(r'#{1,6}\s*'), '')
            .replaceAll(RegExp(r'\*\*(.*?)\*\*'), r'$1')
            .replaceAll(RegExp(r'\*(.*?)\*'), r'$1')
            .replaceAll(RegExp(r'`(.*?)`'), r'$1')
            .replaceAll(RegExp(r'\[([^\]]*)\]\([^)]*\)'), r'$1')
            .trim();
      case DocFormat.csv:
        return content.replaceAll(',', '\t').trim();
      default:
        return content;
    }
  }

  static String _toCsv(String content, DocFormat from) {
    final lines = _toPlainText(content, from).split('\n');
    return lines.map((line) {
      final words = line.split(RegExp(r'\s{2,}|\t'));
      return words.map((w) {
        if (w.contains(',') || w.contains('"') || w.contains('\n')) {
          return '"${w.replaceAll('"', '""')}"';
        }
        return w;
      }).join(',');
    }).join('\n');
  }

  static String _toHtml(String content, DocFormat from, String title) {
    String body;
    switch (from) {
      case DocFormat.markdown:
        body = _markdownToHtml(content);
      case DocFormat.csv:
        body = _csvToHtmlTable(content);
      default:
        body = content.split('\n').map((l) => '<p>${_escapeHtml(l)}</p>').join('\n');
    }

    return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>$title</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; max-width: 800px; margin: 40px auto; padding: 0 20px; line-height: 1.6; color: #333; }
    table { border-collapse: collapse; width: 100%; margin: 20px 0; }
    th, td { border: 1px solid #ddd; padding: 8px 12px; text-align: left; }
    th { background: #f5f5f5; font-weight: 600; }
    code { background: #f0f0f0; padding: 2px 6px; border-radius: 3px; }
    pre { background: #f0f0f0; padding: 16px; border-radius: 6px; overflow-x: auto; }
  </style>
</head>
<body>
$body
</body>
</html>''';
  }

  static String _toMarkdown(String content, DocFormat from) {
    switch (from) {
      case DocFormat.html:
        return _htmlToMarkdown(content);
      case DocFormat.csv:
        return _csvToMarkdownTable(content);
      default:
        return content;
    }
  }

  static String _markdownToHtml(String md) {
    var html = md;
    html = html.replaceAllMapped(RegExp(r'^######\s+(.+)$', multiLine: true), (m) => '<h6>${m[1]}</h6>');
    html = html.replaceAllMapped(RegExp(r'^#####\s+(.+)$', multiLine: true), (m) => '<h5>${m[1]}</h5>');
    html = html.replaceAllMapped(RegExp(r'^####\s+(.+)$', multiLine: true), (m) => '<h4>${m[1]}</h4>');
    html = html.replaceAllMapped(RegExp(r'^###\s+(.+)$', multiLine: true), (m) => '<h3>${m[1]}</h3>');
    html = html.replaceAllMapped(RegExp(r'^##\s+(.+)$', multiLine: true), (m) => '<h2>${m[1]}</h2>');
    html = html.replaceAllMapped(RegExp(r'^#\s+(.+)$', multiLine: true), (m) => '<h1>${m[1]}</h1>');
    html = html.replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => '<strong>${m[1]}</strong>');
    html = html.replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => '<em>${m[1]}</em>');
    html = html.replaceAllMapped(RegExp(r'`(.+?)`'), (m) => '<code>${m[1]}</code>');
    html = html.replaceAllMapped(RegExp(r'\[(.+?)\]\((.+?)\)'), (m) => '<a href="${m[2]}">${m[1]}</a>');
    final lines = html.split('\n');
    final buffer = StringBuffer();
    for (final line in lines) {
      if (line.startsWith('<h') || line.trim().isEmpty) {
        buffer.writeln(line);
      } else {
        buffer.writeln('<p>$line</p>');
      }
    }
    return buffer.toString();
  }

  static String _csvToHtmlTable(String csv) {
    final lines = csv.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return '<p>Empty document</p>';
    final buffer = StringBuffer('<table>\n');
    for (var i = 0; i < lines.length; i++) {
      final cells = _parseCsvLine(lines[i]);
      final tag = i == 0 ? 'th' : 'td';
      buffer.write('  <tr>');
      for (final cell in cells) {
        buffer.write('<$tag>${_escapeHtml(cell)}</$tag>');
      }
      buffer.writeln('</tr>');
    }
    buffer.write('</table>');
    return buffer.toString();
  }

  static String _csvToMarkdownTable(String csv) {
    final lines = csv.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return '';
    final buffer = StringBuffer();
    final header = _parseCsvLine(lines[0]);
    buffer.writeln('| ${header.join(' | ')} |');
    buffer.writeln('| ${header.map((_) => '---').join(' | ')} |');
    for (var i = 1; i < lines.length; i++) {
      final cells = _parseCsvLine(lines[i]);
      buffer.writeln('| ${cells.join(' | ')} |');
    }
    return buffer.toString();
  }

  static String _htmlToMarkdown(String html) {
    var md = html;
    md = md.replaceAll(RegExp(r'<head>.*?</head>', dotAll: true), '');
    md = md.replaceAllMapped(RegExp(r'<h1[^>]*>(.*?)</h1>'), (m) => '# ${m[1]}\n');
    md = md.replaceAllMapped(RegExp(r'<h2[^>]*>(.*?)</h2>'), (m) => '## ${m[1]}\n');
    md = md.replaceAllMapped(RegExp(r'<h3[^>]*>(.*?)</h3>'), (m) => '### ${m[1]}\n');
    md = md.replaceAllMapped(RegExp(r'<strong>(.*?)</strong>'), (m) => '**${m[1]}**');
    md = md.replaceAllMapped(RegExp(r'<b>(.*?)</b>'), (m) => '**${m[1]}**');
    md = md.replaceAllMapped(RegExp(r'<em>(.*?)</em>'), (m) => '*${m[1]}*');
    md = md.replaceAllMapped(RegExp(r'<i>(.*?)</i>'), (m) => '*${m[1]}*');
    md = md.replaceAllMapped(RegExp(r'<code>(.*?)</code>'), (m) => '`${m[1]}`');
    md = md.replaceAllMapped(RegExp(r'<a[^>]*href="([^"]*)"[^>]*>(.*?)</a>'), (m) => '[${m[2]}](${m[1]})');
    md = md.replaceAll(RegExp(r'<br\s*/?>'), '\n');
    md = md.replaceAllMapped(RegExp(r'<p>(.*?)</p>'), (m) => '${m[1]}\n');
    md = md.replaceAll(RegExp(r'<[^>]*>'), '');
    md = md.replaceAll('&amp;', '&').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&nbsp;', ' ');
    return md.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  static List<String> _parseCsvLine(String line) {
    final cells = <String>[];
    var current = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        cells.add(current.toString().trim());
        current = StringBuffer();
      } else {
        current.write(char);
      }
    }
    cells.add(current.toString().trim());
    return cells;
  }

  static String _escapeHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }
}
