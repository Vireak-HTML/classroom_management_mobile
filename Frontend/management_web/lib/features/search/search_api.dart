import '../../core/api/api_service.dart';

extension SearchApi on ApiService {
  Future<Map<String, dynamic>> search(String query) async {
    return await get('/v1/director/search', query: {'q': query}) as Map<String, dynamic>;
  }
}
