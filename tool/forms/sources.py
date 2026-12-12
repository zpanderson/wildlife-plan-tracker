"""TPWD's files the form's page is measured from (S06-17, design 2 and 5.7).

Each is fetched by its address and must have exactly these bytes. A file
whose SHA-256 differs is refused: a new revision of the form is a new
measurement (D49), decided by a person, never taken up by a script.
"""

PWD888_DOC = {
    'name': 'pwd-888.doc',
    'title': 'Wildlife Management Annual Report (PWD-888), Word file',
    'url': 'https://tpwd.texas.gov/publications/pwdforms/media/'
    'pwd_888_w7000_wildlife_management_appraisal_report.doc',
    'sha256': '9c7675501badc52a353ca15bf9110466c88c928f8f25019b7ce389bd0079ac96',
    'bytes': 547840,
    'retrieved': '2026-12-07',
}

PWD885_DOC = {
    'name': 'pwd-885.doc',
    'title': 'Wildlife Management Plan (PWD-885), Word file',
    'url': 'https://tpwd.texas.gov/publications/pwdforms/media/'
    'pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.doc',
    'sha256': '22e5151bb6de2d89f122247f76a8973cac977746126d8c95a187b2da9bb9d66b',
    'bytes': 718336,
    'retrieved': '2026-12-08',
}

PWD885_PDF = {
    'name': 'pwd-885.pdf',
    'title': "Wildlife Management Plan (PWD-885), TPWD's PDF made with Word",
    'url': 'https://tpwd.texas.gov/publications/pwdforms/media/'
    'pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf',
    'sha256': '426efb0d2d09715a278223ebd47faa3c55ba2287454ee2f7d2bfeffd950d6141',
    'bytes': 197617,
    'retrieved': '2026-12-08',
}

ALL = [PWD888_DOC, PWD885_DOC, PWD885_PDF]

# The one picture inside the PWD-888's Word file, TPWD's logo as the form
# prints it (design 5.7 and 6.4): shipped byte for byte (D49, O63).
LOGO_SHA256 = 'cc5d2b8202ff4fb91cc7a75d5e5e30af82918537f994e26d84c30b668cb64a0b'
