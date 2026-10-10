# Workspace Setup Workflow

## 1. Initialize
- `aegis workspace init my-project` ile workspace olustur
- `.aegis/workspace.toml` otomatik olusur

## 2. Add Repos
- `aegis workspace add /path/to/repo1 repo1`
- `aegis workspace add /path/to/repo2 repo2`
- Her repo icin etiket ve aciklama eklenebilir

## 3. Test Connection
- `aegis workspace list` ile tum uyeleri dogrula
- `aegis workspace status` ile git durumlarini kontrol et

## 4. Daily Operations
- `aegis workspace pull` ile toplu guncelleme
- `aegis workspace grep "FIXME"` ile cross-repo arama
- `aegis workspace run "cargo check"` ile toplu derleme

## 5. Maintenance
- `aegis workspace remove old-repo` ile repo cikar
- `aegis workspace switch main-repo` ile odak degistir
