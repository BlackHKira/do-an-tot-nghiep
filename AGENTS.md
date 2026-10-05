# Project Guidelines

## GitHub Actions & CI/CD
- Tất cả secrets và variables trong GitHub Actions đều được quản lý trong GitHub Environment: `env`.
- Bất kỳ job nào trong `.github/workflows/` cần truy cập secrets/variables phải khai báo:
  ```yaml
  environment: env
  ```
