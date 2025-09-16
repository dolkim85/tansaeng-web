<?php
// 아주 간단한 업로드 테스트
echo "<h1>간단 업로드 테스트</h1>";

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    echo "<h2>POST 데이터 수신됨!</h2>";
    echo "<h3>받은 POST 데이터:</h3>";
    echo "<pre>";
    print_r($_POST);
    echo "</pre>";
    
    echo "<h3>받은 FILES 데이터:</h3>";
    echo "<pre>";
    print_r($_FILES);
    echo "</pre>";
    
    if (isset($_FILES['test_file']) && $_FILES['test_file']['error'] === UPLOAD_ERR_OK) {
        $upload_dir = __DIR__ . '/uploads/media/';
        $filename = 'test_' . time() . '_' . $_FILES['test_file']['name'];
        $upload_path = $upload_dir . $filename;
        
        echo "<h3>업로드 시도:</h3>";
        echo "원본파일명: " . $_FILES['test_file']['name'] . "<br>";
        echo "임시경로: " . $_FILES['test_file']['tmp_name'] . "<br>";
        echo "대상경로: " . $upload_path . "<br>";
        echo "파일크기: " . $_FILES['test_file']['size'] . " bytes<br>";
        
        if (move_uploaded_file($_FILES['test_file']['tmp_name'], $upload_path)) {
            echo "<div style='background: green; color: white; padding: 10px;'>✅ 업로드 성공!</div>";
            echo "저장된 경로: " . $upload_path . "<br>";
            
            // 데이터베이스에도 저장 시도
            try {
                require_once __DIR__ . '/classes/Database.php';
                $pdo = Database::getInstance()->getConnection();
                $stmt = $pdo->prepare("INSERT INTO site_settings (setting_key, setting_value) VALUES (?, ?) ON DUPLICATE KEY UPDATE setting_value = ?");
                $db_path = '/uploads/media/' . $filename;
                $result = $stmt->execute(['test_upload', $db_path, $db_path]);
                
                if ($result) {
                    echo "<div style='background: blue; color: white; padding: 10px;'>✅ 데이터베이스 저장도 성공!</div>";
                } else {
                    echo "<div style='background: orange; color: white; padding: 10px;'>⚠️ 파일 업로드 성공, DB 저장 실패</div>";
                }
            } catch (Exception $e) {
                echo "<div style='background: red; color: white; padding: 10px;'>❌ DB 오류: " . $e->getMessage() . "</div>";
            }
        } else {
            echo "<div style='background: red; color: white; padding: 10px;'>❌ 파일 업로드 실패</div>";
        }
    } else {
        echo "<div style='background: orange; color: white; padding: 10px;'>⚠️ 파일이 제대로 전송되지 않음</div>";
        if (isset($_FILES['test_file'])) {
            echo "파일 오류 코드: " . $_FILES['test_file']['error'] . "<br>";
        }
    }
}
?>

<form method="post" enctype="multipart/form-data">
    <h2>파일 업로드 테스트</h2>
    <input type="file" name="test_file" required><br><br>
    <button type="submit">업로드 테스트</button>
</form>

<h2>현재 업로드 폴더 상태:</h2>
<?php
$upload_dir = __DIR__ . '/uploads/media/';
if (is_dir($upload_dir)) {
    $files = scandir($upload_dir);
    echo "<ul>";
    foreach ($files as $file) {
        if ($file != '.' && $file != '..') {
            echo "<li>$file</li>";
        }
    }
    echo "</ul>";
} else {
    echo "업로드 디렉토리가 없습니다: " . $upload_dir;
}
?>

<h2>현재 데이터베이스 상태:</h2>
<?php
try {
    require_once __DIR__ . '/classes/Database.php';
    $pdo = Database::getInstance()->getConnection();
    $result = $pdo->query("SELECT * FROM site_settings ORDER BY updated_at DESC LIMIT 5")->fetchAll();
    
    if (empty($result)) {
        echo "데이터베이스에 설정이 없습니다.";
    } else {
        echo "<table border='1'>";
        echo "<tr><th>키</th><th>값</th><th>업데이트</th></tr>";
        foreach ($result as $row) {
            echo "<tr><td>{$row['setting_key']}</td><td>{$row['setting_value']}</td><td>{$row['updated_at']}</td></tr>";
        }
        echo "</table>";
    }
} catch (Exception $e) {
    echo "DB 오류: " . $e->getMessage();
}
?>