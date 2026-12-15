# signature_hash Schema

```txt
http://schema.nethserver.org/traefik/list-certificates-v2-output.json#/$defs/tlscert/properties/signature_hash
```

Hash algorithm of the certificate signature, e.g. SHA-256, SHA-1. Null if the signature algorithm has no separate hash, e.g. Ed25519

| Abstract            | Extensible | Status         | Identifiable            | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                            |
| :------------------ | :--------- | :------------- | :---------------------- | :---------------- | :-------------------- | :------------------ | :---------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | Unknown identifiability | Forbidden         | Allowed               | none                | [list-certificates-v2-output.json\*](traefik/list-certificates-v2-output.json "open original schema") |

## signature_hash Type

`string`
