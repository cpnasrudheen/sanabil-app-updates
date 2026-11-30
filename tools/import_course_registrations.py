"""Import historic Google Forms CSV ZIP exports into Firestore.

Run locally. Keep your service-account JSON private and do not commit it.
"""
import argparse
import csv
import hashlib
import io
import zipfile
from datetime import datetime

import firebase_admin
from firebase_admin import credentials, firestore

PROJECT_ID = "markazsanabilululoom-e5643"


def first(row, *names):
    for name in names:
        value = row.get(name, "")
        if value and value.strip():
            return value.strip()
    return ""


def parse_timestamp(value):
    value = (value or "").strip()
    for fmt in ("%Y/%m/%d %I:%M:%S %p GMT+5:30", "%Y/%m/%d %I:%M:%S %p", "%Y-%m-%d %H:%M:%S"):
        try:
            return datetime.strptime(value, fmt)
        except ValueError:
            pass
    return None


def rows_from_zip(path):
    with zipfile.ZipFile(path) as archive:
        csv_name = next((name for name in archive.namelist() if name.lower().endswith(".csv")), None)
        if not csv_name:
            raise ValueError(f"No CSV found in {path}")
        text = archive.read(csv_name).decode("utf-8-sig", errors="replace")
        yield from csv.DictReader(io.StringIO(text))


def import_file(db, path, course_id, course_title, dry_run=False):
    count = 0
    for row in rows_from_zip(path):
        timestamp = first(row, "Timestamp")
        phone = first(row, "Phone Number")
        name = first(row, "Name in English(Block Letters)")
        # Stable ID makes rerunning this importer safe (no duplicate documents).
        seed = "|".join([course_id, timestamp, phone, name])
        doc_id = "legacy_" + hashlib.sha256(seed.encode("utf-8")).hexdigest()[:32]
        parsed = parse_timestamp(timestamp)
        record = {
            "courseId": course_id,
            "courseName": course_title,
            "source": "google_form_import",
            "legacyTimestamp": timestamp,
            "createdAt": parsed,
            "status": "pending",
            "paymentStatus": "pending_review",
            "confirmation": first(row, "നിര്‍ദ്ദേശങ്ങള്‍ വായിച്ച് ഉറപ്പ് വരുത്തി"),
            "feePaymentMethod": first(row, "കോഴ്സ് ഫീ അടച്ചു."),
            "feeReceiptUrl": first(row, "കോഴ്സ് ഫീ അടച്ചതിന്‍റെ സ്ലിപ് അപ്ലോഡ് ചെയ്യുക."),
            "nameEnglish": name,
            "nameArabic": first(row, "Name in Arabic"),
            "photoUrl": first(row, "Upload Photo"),
            "dateOfBirth": first(row, "Date of Birth"),
            "identityDocumentType": "",
            "identityDocumentUrl": first(row, "Adhaar / Passport / Birth Certificate"),
            "fatherName": first(row, "Name of Father"),
            "fullAddress": first(row, "Full Address"),
            "phoneNumber": phone,
            "whatsappNumber": first(row, "Whatsapp Number"),
            "placeCenter": first(row, "Place", "Place / center"),
            "legacyFields": {str(k): str(v or "") for k, v in row.items()},
            "importedAt": firestore.SERVER_TIMESTAMP,
        }
        if not dry_run:
            db.collection("courseRegistrations").document(doc_id).set(record, merge=True)
        count += 1
    return count


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--service-account", required=True, help="Path to your private Firebase service-account JSON")
    parser.add_argument("--without-classes", required=True, help="ZIP export for SANABIL WITHOUT CLASS")
    parser.add_argument("--live-classes", required=True, help="ZIP export for SANABIL LIVE CLASS")
    parser.add_argument("--dry-run", action="store_true", help="Count records without writing")
    args = parser.parse_args()

    cred = credentials.Certificate(args.service_account)
    firebase_admin.initialize_app(cred, {"projectId": PROJECT_ID})
    db = firestore.client()
    no_class_count = import_file(db, args.without_classes, "without_class", "SANABIL WITHOUT CLASS", args.dry_run)
    live_count = import_file(db, args.live_classes, "live_class", "SANABIL LIVE CLASS", args.dry_run)
    print(f"Without Class: {no_class_count}")
    print(f"Live Class: {live_count}")
    print(f"Total: {no_class_count + live_count}")
    print("Dry run only; no Firestore writes." if args.dry_run else "Import complete. Existing stable IDs were merged, not duplicated.")


if __name__ == "__main__":
    main()
