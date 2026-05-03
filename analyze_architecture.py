import os
import re
from collections import defaultdict
import json

def analyze():
    base_dir = r"c:\Users\My\Desktop\hr360\lib"
    services = []
    screens = []
    external_calls = defaultdict(int)
    db_calls = defaultdict(int)
    
    for root, dirs, files in os.walk(base_dir):
        for file in files:
            if file.endswith('.dart'):
                with open(os.path.join(root, file), 'r', encoding='utf-8', errors='ignore') as f:
                    content = f.read()
                    
                    if 'services\\' in root or 'services/' in root:
                        services.append(file.replace('.dart', ''))
                    if 'screens\\' in root or 'screens/' in root:
                        screens.append(file.replace('.dart', ''))
                        
                    if 'FirebaseFirestore' in content or 'cloud_firestore' in content:
                        external_calls['Firestore'] += 1
                    if 'FirebaseMessaging' in content:
                        external_calls['FirebaseMessaging'] += 1
                    if 'FirebaseAuth' in content:
                        external_calls['FirebaseAuth'] += 1
                    if 'http.get' in content or 'http.post' in content or 'dio' in content.lower():
                        external_calls['HTTP_API'] += 1
                    if 'GoogleGenerativeAI' in content or 'gemini' in content.lower():
                        external_calls['Gemini_AI'] += 1
                    if 'Supabase' in content:
                        external_calls['Supabase'] += 1
                    if 'sqflite' in content or 'Database' in content:
                        db_calls['SQLite'] += 1
                        
    print("Services Found:", len(services))
    print("Screens Found:", len(screens))
    print("External Providers:", dict(external_calls))
    print("Database Providers:", dict(db_calls))

if __name__ == '__main__':
    analyze()
