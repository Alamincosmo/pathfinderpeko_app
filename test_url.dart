import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final res = await http.get(Uri.parse('https://api.github.com/repos/Alamincosmo/SSC/git/trees/main?recursive=1'));
  if (res.statusCode == 200) {
    final data = json.decode(res.body);
    final tree = data['tree'] as List;
    for (var item in tree) {
      if (item['path'].startsWith('Students/') && item['path'].endsWith('.json')) {
        print(item['path']);
      }
    }
  }
}
