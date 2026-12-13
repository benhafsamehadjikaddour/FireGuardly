# from cryptography.fernet import Fernet

# # Generate a key (do this once and store it securely)
# # key = Fernet.generate_key()
# # print(key.decode())  # Uncomment this line to generate a key

# # Use your actual key here
# key = b'2gC6VFHI2xhqqL_Uzl625vs5u5Ch82HCQshnxkOO99o='
# fernet = Fernet(key)

# # Original system code to encrypt
# original_code = "abc123"  # Replace with your actual system code
# encrypted_code = fernet.encrypt(original_code.encode())
# print(f"Encrypted: {encrypted_code}")

# # Now try to decrypt it
# try:
#     decrypted_code = fernet.decrypt(encrypted_code)
#     print(f"Decrypted: {decrypted_code.decode()}")
# except Exception as e:
#     print(f"Decryption failed: {e}")

# from cryptography.fernet import Fernet

#    # Use your actual key here
# key = b'2gC6VFHI2xhqqL_Uzl625vs5u5Ch82HCQshnxkOO99o='
# fernet = Fernet(key)

#    # Replace with an actual encrypted system_code from your database
# encrypted_code = b'gAAAAABoNGY-RiW8kN3THKu6V91SHY-putv7EQ011agR1-0ChsjgDiymk-9nABbnL5vyAU2hmWEwnFJf5Mgy4e1sYWmgxzRF3A=='  # Example encrypted value

# try:
#        decrypted_code = fernet.decrypt(encrypted_code)
#        print(f"Decrypted: {decrypted_code.decode()}")
# except Exception as e:
#        print(f"Decryption failed: {e}")

