# weak_key Schema

```txt
http://schema.nethserver.org/traefik/list-certificates-v2-output.json#/$defs/tlscert/properties/weak_key
```

True if the key is below RSA 4096 or ECDSA P-384, or is DSA, Ed25519 or Ed448, or if the signature hash is SHA-1 or MD5. Unknown key types are not weak

| Abstract            | Extensible | Status         | Identifiable            | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                            |
| :------------------ | :--------- | :------------- | :---------------------- | :---------------- | :-------------------- | :------------------ | :---------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | Unknown identifiability | Forbidden         | Allowed               | none                | [list-certificates-v2-output.json\*](traefik/list-certificates-v2-output.json "open original schema") |

## weak_key Type

`boolean`
