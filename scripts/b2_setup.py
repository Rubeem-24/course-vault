# Run once: pip install b2sdk, then python b2_setup.py
from getpass import getpass
from b2sdk.v2 import B2Api, InMemoryAccountInfo

api = B2Api(InMemoryAccountInfo())
api.authorize_account("production", input("Master keyID: ").strip(), getpass("Master applicationKey: ").strip())

api.get_bucket_by_name("rubeem-mysemesters-files").update(
    # lets your website upload and open files
    cors_rules=[{
        "corsRuleName": "website",
        "allowedOrigins": ["https://rubeem-24.github.io"],
        "allowedHeaders": ["*"],
        "allowedOperations": ["s3_put", "s3_get", "s3_head"],
        "maxAgeSeconds": 3600,
    }],
    # really removes deleted files, so they stop using space
    lifecycle_rules=[{"fileNamePrefix": "", "daysFromHidingToDeleting": 1, "daysFromUploadingToHiding": None}],
)
print("Done")
