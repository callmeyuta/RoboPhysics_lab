import 'app_language.dart';
import 'practice_ui_strings.dart';

/// Returns [key] in [lang], falling back to English, with `{name}` placeholders filled from [args].
String translate(String key, AppLanguage lang, [Map<String, Object> args = const {}]) {
  final entry = uiStrings[key];
  var text = entry?[lang] ?? entry?[AppLanguage.en] ?? key;
  args.forEach((name, value) => text = text.replaceAll('{$name}', '$value'));
  return text;
}

const _id = AppLanguage.id, _en = AppLanguage.en, _zh = AppLanguage.zh;
const _ja = AppLanguage.ja, _ms = AppLanguage.ms, _ko = AppLanguage.ko;

/// Every piece of app text outside the lessons themselves.
/// Lesson content (titles, summaries, variables, code notes) is translated per topic.
const Map<String, Map<AppLanguage, String>> uiStrings = {
  // ───────────────────────────── Language menu ─────────────────────────────
  'language': {_id: 'Bahasa', _en: 'Language', _zh: '语言', _ja: '言語', _ms: 'Bahasa', _ko: '언어'},
  'language.untranslated': {
    _id: 'Pelajaran ini belum diterjemahkan, jadi ditampilkan dalam bahasa Inggris.',
    _en: 'This lesson is not translated yet, so it is shown in English.',
    _zh: '本课尚未翻译，因此以英文显示。',
    _ja: 'このレッスンはまだ翻訳されていないため、英語で表示しています。',
    _ms: 'Pelajaran ini belum diterjemahkan, jadi ia dipaparkan dalam bahasa Inggeris.',
    _ko: '이 단원은 아직 번역되지 않아 영어로 표시됩니다.',
  },

  // ───────────────────────────── Home screen ─────────────────────────────
  'home.tagline': {
    _id: 'Fisika, elektronika, kinematika robot, dan dinamika robot, dari SMP hingga perguruan tinggi tingkat lanjut. '
        'Ubah variabel apa pun dan lihat apa yang terjadi pada hasilnya.',
    _en: 'Physics, electronics, robot kinematics and robot dynamics, from junior high to advanced university. '
        'Change any variable and see what happens to the answer.',
    _zh: '物理、电子、机器人运动学和机器人动力学，从初中到大学高年级。改变任何一个变量，看看答案会怎样变化。',
    _ja: '物理、電子工学、ロボットの運動学と動力学を、中学レベルから大学の上級レベルまで。'
        '変数を変えると、答えがどう変わるかがすぐに見えます。',
    _ms: 'Fizik, elektronik, kinematik robot dan dinamik robot, dari sekolah menengah rendah hingga universiti peringkat lanjutan. '
        'Ubah mana-mana pemboleh ubah dan lihat apa yang berlaku pada jawapannya.',
    _ko: '물리, 전자공학, 로봇 기구학과 로봇 동역학을 중학교 수준부터 대학 고급 과정까지. '
        '변수를 바꾸면 답이 어떻게 달라지는지 바로 볼 수 있습니다.',
  },
  'home.searchHint': {
    _id: 'Cari rumus atau topik, mis. "gelombang", "kapasitor", "rasio roda gigi", "kinematika balik"',
    _en: 'Find a formula or topic, e.g. "wavelength", "capacitor", "gear ratio", "inverse kinematics"',
    _zh: '搜索公式或主题，例如“波长”“电容”“齿轮比”“逆运动学”',
    _ja: '公式やトピックを検索（例：「波長」「コンデンサ」「ギア比」「逆運動学」）',
    _ms: 'Cari formula atau topik, cth. "gelombang", "kapasitor", "nisbah gear", "kinematik songsang"',
    _ko: '공식이나 주제 검색 (예: "파장", "축전기", "기어비", "역기구학")',
  },
  'home.allLevels': {_id: 'Semua tingkat', _en: 'All levels', _zh: '全部级别', _ja: 'すべてのレベル', _ms: 'Semua peringkat', _ko: '모든 수준'},
  'home.noTopicsAtLevel': {
    _id: 'Belum ada topik di tingkat ini.',
    _en: 'No topics at this level yet.',
    _zh: '这个级别还没有主题。',
    _ja: 'このレベルのトピックはまだありません。',
    _ms: 'Belum ada topik pada peringkat ini.',
    _ko: '이 수준에는 아직 주제가 없습니다.',
  },
  'home.noMatch': {
    _id: 'Belum ada topik yang cocok dengan "{query}" di tingkat ini.',
    _en: 'No topic matches "{query}" at this level yet.',
    _zh: '这个级别还没有与“{query}”匹配的主题。',
    _ja: 'このレベルには「{query}」に一致するトピックがまだありません。',
    _ms: 'Belum ada topik yang sepadan dengan "{query}" pada peringkat ini.',
    _ko: '이 수준에는 아직 "{query}"와(과) 일치하는 주제가 없습니다.',
  },
  'home.step': {_id: 'Langkah {n}', _en: 'Step {n}', _zh: '第 {n} 步', _ja: 'ステップ {n}', _ms: 'Langkah {n}', _ko: '{n}단계'},
  'home.includesCode': {
    _id: 'termasuk kode {language}',
    _en: 'includes {language} code',
    _zh: '附 {language} 代码',
    _ja: '{language} コード付き',
    _ms: 'termasuk kod {language}',
    _ko: '{language} 코드 포함',
  },

  // ───────────────────────────── Tracks ─────────────────────────────
  'track.physics.title': {_id: 'Dasar-dasar fisika', _en: 'Physics foundations', _zh: '物理基础', _ja: '物理の基礎', _ms: 'Asas fizik', _ko: '물리학 기초'},
  'track.physics.subtitle': {
    _id: 'Rumus yang dipatuhi setiap robot: gerak, energi, gaya, gelombang, dan osilasi.',
    _en: 'The formulas every robot obeys: motion, energy, forces, waves and oscillation.',
    _zh: '每个机器人都遵循的公式：运动、能量、力、波和振动。',
    _ja: 'すべてのロボットが従う公式：運動、エネルギー、力、波、振動。',
    _ms: 'Formula yang dipatuhi oleh setiap robot: gerakan, tenaga, daya, gelombang dan ayunan.',
    _ko: '모든 로봇이 따르는 공식: 운동, 에너지, 힘, 파동, 진동.',
  },
  'track.electronics.title': {_id: 'Elektronika', _en: 'Electronics', _zh: '电子学', _ja: '電子工学', _ms: 'Elektronik', _ko: '전자공학'},
  'track.electronics.subtitle': {
    _id: 'Dari satu resistor hingga transistor dan PWM: sistem saraf setiap robot.',
    _en: 'From a single resistor to transistors and PWM: the nervous system of every robot.',
    _zh: '从一个电阻到晶体管和 PWM：每个机器人的神经系统。',
    _ja: '1 本の抵抗からトランジスタ、PWM まで：すべてのロボットの神経系。',
    _ms: 'Daripada satu perintang hingga transistor dan PWM: sistem saraf setiap robot.',
    _ko: '저항 하나에서 트랜지스터와 PWM까지: 모든 로봇의 신경계.',
  },
  'track.robotics.title': {_id: 'Kinematika robot', _en: 'Robot kinematics', _zh: '机器人运动学', _ja: 'ロボットの運動学', _ms: 'Kinematik robot', _ko: '로봇 기구학'},
  'track.robotics.subtitle': {
    _id: 'Kerangka acuan, lengan, dan roda: di mana benda berada dan bagaimana ia bergerak.',
    _en: 'Frames, arms and wheels: where things are and how they move.',
    _zh: '坐标系、机械臂和轮子：物体在哪里，又如何运动。',
    _ja: '座標系、アーム、車輪：物がどこにあり、どう動くか。',
    _ms: 'Kerangka rujukan, lengan dan roda: di mana sesuatu berada dan bagaimana ia bergerak.',
    _ko: '좌표계, 팔, 바퀴: 물체가 어디에 있고 어떻게 움직이는가.',
  },
  'track.dynamics.title': {
    _id: 'Dinamika & kendali robot',
    _en: 'Robot dynamics & control',
    _zh: '机器人动力学与控制',
    _ja: 'ロボットの動力学と制御',
    _ms: 'Dinamik & kawalan robot',
    _ko: '로봇 동역학과 제어',
  },
  'track.dynamics.subtitle': {
    _id: 'Roda gigi, motor, torsi, dan umpan balik: apa yang dibutuhkan agar robot bergerak.',
    _en: 'Gears, motors, torques and feedback: what it takes to make a robot move.',
    _zh: '齿轮、电机、力矩和反馈：让机器人动起来需要什么。',
    _ja: 'ギア、モーター、トルク、フィードバック：ロボットを動かすために必要なもの。',
    _ms: 'Gear, motor, tork dan suap balik: apa yang diperlukan untuk menggerakkan robot.',
    _ko: '기어, 모터, 토크, 피드백: 로봇을 움직이는 데 필요한 것.',
  },

  // ───────────────────────────── Levels ─────────────────────────────
  'level.1': {_id: 'SMP', _en: 'Junior high', _zh: '初中', _ja: '中学校', _ms: 'Menengah rendah', _ko: '중학교'},
  'level.2': {_id: 'SMA/SMK', _en: 'High school', _zh: '高中', _ja: '高校', _ms: 'Menengah atas', _ko: '고등학교'},
  'level.3': {_id: 'Perguruan tinggi', _en: 'University', _zh: '大学', _ja: '大学', _ms: 'Universiti', _ko: '대학교'},
  'level.4': {_id: 'Perguruan tinggi lanjut', _en: 'Advanced university', _zh: '大学高年级', _ja: '大学（上級）', _ms: 'Universiti lanjutan', _ko: '대학 고급'},

  // ───────────────────────────── Topic page ─────────────────────────────
  'topic.labDescription': {
    _id: 'Gambar interaktif untuk {title}. {summary}',
    _en: 'Interactive drawing for {title}. {summary}',
    _zh: '{title}的互动图示。{summary}',
    _ja: '{title}のインタラクティブな図。{summary}',
    _ms: 'Lukisan interaktif untuk {title}. {summary}',
    _ko: '{title}의 인터랙티브 그림. {summary}',
  },
  'topic.keyFormulas': {_id: 'RUMUS UTAMA', _en: 'KEY FORMULAS', _zh: '关键公式', _ja: '主な公式', _ms: 'FORMULA UTAMA', _ko: '핵심 공식'},
  'topic.lab': {_id: 'Lab interaktif', _en: 'Interactive lab', _zh: '互动实验', _ja: 'インタラクティブ実験', _ms: 'Makmal interaktif', _ko: '인터랙티브 실험'},
  'topic.labHint': {
    _id: 'Geser penggeser atau ketik nilainya, lalu lihat gambar dan angkanya berubah.',
    _en: 'Move a slider or type a value, and watch the picture and the numbers change.',
    _zh: '拖动滑块或输入数值，观察图像和数字的变化。',
    _ja: 'スライダーを動かすか値を入力すると、図と数値が変わります。',
    _ms: 'Gerakkan peluncur atau taip nilainya, dan lihat gambar serta nombornya berubah.',
    _ko: '슬라이더를 움직이거나 값을 입력해 그림과 숫자가 바뀌는 것을 확인하세요.',
  },
  'slider.typeValue': {
    _id: 'Ketik nilai untuk {name}',
    _en: 'Type a value for {name}',
    _zh: '输入{name}的数值',
    _ja: '{name}の値を入力',
    _ms: 'Taip nilai untuk {name}',
    _ko: '{name} 값 입력',
  },
  'slider.clamped': {
    _id: '{typed} di luar rentang ({min} sampai {max}), jadi diatur ke {value}.',
    _en: '{typed} is outside the range ({min} to {max}), so it was set to {value}.',
    _zh: '{typed} 超出范围（{min} 到 {max}），已设为 {value}。',
    _ja: '{typed} は範囲外です（{min}〜{max}）。{value} に設定しました。',
    _ms: '{typed} di luar julat ({min} hingga {max}), jadi ditetapkan kepada {value}.',
    _ko: '{typed}은(는) 범위({min}~{max})를 벗어나 {value}(으)로 설정했습니다.',
  },
  'topic.tryThis': {_id: 'Coba ini', _en: 'Try this', _zh: '试一试', _ja: 'やってみよう', _ms: 'Cuba ini', _ko: '해 보세요'},
  'topic.variables': {
    _id: 'Arti setiap variabel',
    _en: 'What each variable means',
    _zh: '各变量的含义',
    _ja: '各変数の意味',
    _ms: 'Maksud setiap pemboleh ubah',
    _ko: '각 변수의 의미',
  },
  'topic.assumptions': {
    _id: 'Asumsi & pendekatan',
    _en: 'Assumptions & approximations',
    _zh: '假设与近似',
    _ja: '仮定と近似',
    _ms: 'Andaian & penghampiran',
    _ko: '가정과 근사',
  },
  'topic.assumptionsLead': {
    _id: 'Setiap rumus adalah model. Rumus ini mengasumsikan:',
    _en: 'Every formula is a model. This one assumes:',
    _zh: '每个公式都是一个模型。这个公式假设：',
    _ja: 'どの公式もモデルです。この公式は次のことを仮定しています：',
    _ms: 'Setiap formula ialah model. Formula ini mengandaikan:',
    _ko: '모든 공식은 모델입니다. 이 공식은 다음을 가정합니다:',
  },
  'topic.whyCare': {
    _id: 'Mengapa penting dalam robotika',
    _en: 'Why roboticists care',
    _zh: '为什么机器人工程师关心它',
    _ja: 'ロボット工学で大切な理由',
    _ms: 'Mengapa penting dalam robotik',
    _ko: '로봇 공학에서 중요한 이유',
  },
  'topic.code': {_id: 'Tulis kodenya', _en: 'Code it', _zh: '写成代码', _ja: 'コードにしてみよう', _ms: 'Tulis kodnya', _ko: '코드로 작성하기'},

  // Phone tabs (narrow screens).
  'tab.controls': {_id: 'Kontrol', _en: 'Controls', _zh: '控制', _ja: '操作', _ms: 'Kawalan', _ko: '조작'},
  'tab.formulas': {_id: 'Rumus', _en: 'Formulas', _zh: '公式', _ja: '公式', _ms: 'Formula', _ko: '공식'},
  'tab.tryThis': {_id: 'Coba ini', _en: 'Try this', _zh: '试一试', _ja: 'やってみよう', _ms: 'Cuba ini', _ko: '해 보기'},
  'tab.variables': {_id: 'Variabel', _en: 'Variables', _zh: '变量', _ja: '変数', _ms: 'Pemboleh ubah', _ko: '변수'},
  'tab.assumptions': {_id: 'Asumsi', _en: 'Assumptions', _zh: '假设', _ja: '仮定', _ms: 'Andaian', _ko: '가정'},
  'tab.whyItMatters': {_id: 'Mengapa penting', _en: 'Why it matters', _zh: '为何重要', _ja: 'なぜ大切か', _ms: 'Mengapa penting', _ko: '왜 중요한가'},
  'tab.code': {_id: 'Kode', _en: 'Code', _zh: '代码', _ja: 'コード', _ms: 'Kod', _ko: '코드'},

  // Sound and playback.
  'settings': {_id: 'Pengaturan', _en: 'Settings', _zh: '设置', _ja: '設定', _ms: 'Tetapan', _ko: '설정'},
  'sound': {_id: 'Suara', _en: 'Sound', _zh: '声音', _ja: 'サウンド', _ms: 'Bunyi', _ko: '소리'},
  'sound.labEffects': {
    _id: 'Efek suara lab',
    _en: 'Lab sound effects',
    _zh: '实验音效',
    _ja: '実験の効果音',
    _ms: 'Kesan bunyi makmal',
    _ko: '실험 효과음',
  },
  'sound.unsupported': {
    _id: 'Suara tidak tersedia di perangkat ini',
    _en: "Sound isn't available on this device",
    _zh: '此设备不支持声音',
    _ja: 'この端末ではサウンドを使えません',
    _ms: 'Bunyi tidak tersedia pada peranti ini',
    _ko: '이 기기에서는 소리를 쓸 수 없습니다',
  },
  'play': {_id: 'Putar', _en: 'Play', _zh: '播放', _ja: '再生', _ms: 'Main', _ko: '재생'},
  'pause': {_id: 'Jeda', _en: 'Pause', _zh: '暂停', _ja: '一時停止', _ms: 'Jeda', _ko: '일시 정지'},
  'restart': {_id: 'Mulai ulang', _en: 'Restart', _zh: '重新开始', _ja: '最初から', _ms: 'Mula semula', _ko: '다시 시작'},
  'drawing.fallback': {
    _id: 'Gambar interaktif.',
    _en: 'Interactive drawing.',
    _zh: '互动图示。',
    _ja: 'インタラクティブな図。',
    _ms: 'Lukisan interaktif.',
    _ko: '인터랙티브 그림.',
  },

  // ───────────────────────────── Code explainer ─────────────────────────────
  'code.copy': {_id: 'Salin kode', _en: 'Copy code', _zh: '复制代码', _ja: 'コードをコピー', _ms: 'Salin kod', _ko: '코드 복사'},
  'code.copied': {_id: 'Kode disalin', _en: 'Code copied', _zh: '代码已复制', _ja: 'コードをコピーしました', _ms: 'Kod disalin', _ko: '코드를 복사했습니다'},
  'code.tapHint': {
    _id: 'Ketuk baris yang bertanda titik (•) untuk melihat fungsinya.',
    _en: 'Tap a line with a dot (•) to see what it does.',
    _zh: '点击带圆点（•）的行，查看它的作用。',
    _ja: '点（•）の付いた行をタップすると、その行の働きが表示されます。',
    _ms: 'Ketik baris yang bertanda titik (•) untuk melihat fungsinya.',
    _ko: '점(•)이 있는 줄을 누르면 그 줄이 하는 일을 볼 수 있습니다.',
  },
  'code.line': {_id: 'Baris {n}', _en: 'Line {n}', _zh: '第 {n} 行', _ja: '{n} 行目', _ms: 'Baris {n}', _ko: '{n}번째 줄'},
  'code.nothingSpecial': {
    _id: 'Tidak ada yang istimewa di baris ini.',
    _en: 'Nothing special on this line.',
    _zh: '这一行没有特别之处。',
    _ja: 'この行に特別な処理はありません。',
    _ms: 'Tiada apa-apa yang istimewa pada baris ini.',
    _ko: '이 줄에는 특별한 내용이 없습니다.',
  },
  'code.explainAll': {
    _id: 'Jelaskan setiap baris',
    _en: 'Explain every line',
    _zh: '逐行解释',
    _ja: 'すべての行を説明',
    _ms: 'Terangkan setiap baris',
    _ko: '모든 줄 설명하기',
  },
  'code.hideExplain': {
    _id: 'Sembunyikan penjelasan per baris',
    _en: 'Hide line-by-line explanation',
    _zh: '隐藏逐行解释',
    _ja: '行ごとの説明を隠す',
    _ms: 'Sembunyikan penerangan setiap baris',
    _ko: '줄별 설명 숨기기',
  },
  'code.needs': {
    _id: 'Yang dibutuhkan kode ini',
    _en: 'What this code needs',
    _zh: '这段代码需要什么',
    _ja: 'このコードに必要なもの',
    _ms: 'Apa yang diperlukan oleh kod ini',
    _ko: '이 코드에 필요한 것',
  },
  'code.tips': {_id: 'Tips pemrograman', _en: 'Coding tips', _zh: '编程技巧', _ja: 'コーディングのヒント', _ms: 'Petua pengekodan', _ko: '코딩 팁'},

  // Practice questions (lib/l10n/practice_ui_strings.dart).
  ...practiceUiStrings,
};
