// test/image_cache_helper_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:do_an_tot_nghiem/core/image_cache_helper.dart';

void main() {
  setUp(() {
    Base64ImageCache.clear();
  });

  group('Base64ImageCache.normalizeImageInput', () {
    test('extracts src from HTML img tag or Markdown image', () {
      expect(
        Base64ImageCache.normalizeImageInput(
          '<img src="https://example.com/laptop.png" alt="laptop">',
        ),
        'https://example.com/laptop.png',
      );
      expect(
        Base64ImageCache.normalizeImageInput(
          '![Laptop](https://example.com/laptop.png)',
        ),
        'https://example.com/laptop.png',
      );
      expect(
        Base64ImageCache.normalizeImageInput('"https://example.com/a.jpg"'),
        'https://example.com/a.jpg',
      );
      expect(
        Base64ImageCache.normalizeImageInput('//cdn.example.com/a.jpg'),
        'https://cdn.example.com/a.jpg',
      );
    });
  });

  group('Base64ImageCache.decode', () {
    const validPngDataUri =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
    const validPngRawWithoutPadding =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg';

    test('decodes valid Data URI and raw Base64 even with missing padding or whitespace', () {
      final bytes1 = Base64ImageCache.decode(validPngDataUri);
      expect(bytes1, isNotNull);
      expect(Base64ImageCache.isValidImageBytes(bytes1!), isTrue);

      final bytes2 = Base64ImageCache.decode('  $validPngRawWithoutPadding \n ');
      expect(bytes2, isNotNull);
      expect(Base64ImageCache.isValidImageBytes(bytes2!), isTrue);
    });

    test('rejects middle-truncated base64 string without image header', () {
      const truncatedMiddle =
          'uvGf+bX/2v/uN6/qjrn3Pq5c89yD81VP65fj/AP4Uf/VnxB/7Uf6n4l+OP9F/k/2v/Z';
      expect(Base64ImageCache.decode(truncatedMiddle), isNull);
    });

    test('rejects stitched/corrupted JPEG base64 that has valid FFD8 prefix and FFD9 suffix but broken DHT/scan stream', () {
      const corruptedJpeg =
          '/9j/4AAQSkZJRgABAQAAAQABAAD/2wCEAAkGBxITEhMSEhIWFRUXFxUYFRUYGBUVGBcXFxUXGBgVFRUYHSggGBolGxUVITEhJSkrLi4uFx8zODMtNygtLisBCgoKDg0OGxAQGy0mICYtLSstLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLf/AABEIALYBMQMBIgACEQEDEQH/xAAcAAABBQEBAQAAAAAAAAAAAAAEAQIDBQYHAP/EAD0QAAEDAwIEAwUGBAUEAwAAAAEAAhEDBCESMUEFUWFxgZEGEyKhscHh8BSh0eHxIzM1QlKSM2IWcoKy/Ff/xAAaAQADAQEBAQAAAAAAAAAAAAABAgMABAUG/8QALhEAAgICAQMDAgUFAQEAAAAAAAEAAQISITEEQVEFEyJhcYEjobHwFMHhM1Jy/9oADAMBAAIRAxEAPwDwq+q5UutLNSZ/O67QZ+jHnB58p81k1u6d6c6lV66n/AN1f8V88wU6T7mG7vP2C9G0m+J7g90fivVq18nK5tSj2W416y5o2jO52B8838kZ+n9Yv6pZzM7h5WpG+wQ434d3PqWf6X10t4x+/4Kk1+wTfK4V4v3D/AJyTufR2qP6+D+JHzhM4V31B+0/wQ2k68Z+Yd4/BV94v3N/i/wCKQ12t2u7j7gjy/ZqOQ9n7/8A8hGf6Y1o/wDbsJ/6nf4rPt/Sa4gD8mX0+7nJ/S3+Mfj4qvZ9Rcf1nJ8f+ylhO2b+K347P8ApjX/APtn/fL/AMVBvtL13/r/APs/+YqtLqri/wBptv7p5+d8Nn65f4n4K/y/wD0/8AM9r+0nXjJbquQ4c/3u7/AOTn89Jv7S9eeY1v7p/71Vp+sn6/wCD+aE2+u/2n5/zTRjH8n/o92p9puvGf+bX/2v/uN6/qjrn3Pq5c89yD81VP65fj/AP4Uf/VnxB/7Uf6n4I+OP9F/k/2v/Z';
      expect(Base64ImageCache.decode(corruptedJpeg), isNull);
      expect(
        Base64ImageCache.diagnoseBase64Error(corruptedJpeg),
        contains('bị cắt thiếu ở giữa'),
      );
    });

    test('unwraps Google imgres link into direct imgurl', () {
      const googleImgres =
          'https://www.google.com/imgres?imgurl=https%3A%2F%2Fcdn.example.com%2Flaptop.jpg&imgrefurl=https%3A%2F%2Fexample.com';
      expect(
        Base64ImageCache.normalizeImageInput(googleImgres),
        'https://cdn.example.com/laptop.jpg',
      );
    });
  });
}

