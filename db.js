const mysql = require('mysql2');

const setsuzoku = mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: 'root',
    database: 'reboot_galaxy',
    charset: 'utf8mb4'
});

setsuzoku.connect(function(err) {
    if (err) { console.error('接続エラー:', err.message); return; }
    console.log('MySQL に接続しました！');
});

module.exports = setsuzoku;