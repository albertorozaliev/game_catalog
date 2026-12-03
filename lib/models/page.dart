class AppPage<T> {
  final List<T> content;
  final int currentPage;
  final int pageSize;
  final int totalElements;

  AppPage({
    required this.content,
    required this.currentPage,
    required this.pageSize,
    required this.totalElements,
  });

  int get totalPages =>
      totalElements == 0 ? 1 : (totalElements / pageSize).ceil();

  bool get hasPrevious => currentPage > 0;
  bool get hasNext => currentPage < totalPages - 1;
}
