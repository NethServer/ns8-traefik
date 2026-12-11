# key Schema

```txt
http://schema.nethserver.org/traefik/list-certificates-v2-output.json#/$defs/tlscert/properties/key
```

Public key type and size or curve, e.g. RSA 4096, ECDSA P-384, Ed25519, ML-DSA-65; Unknown if the key type is not known

| Abstract            | Extensible | Status         | Identifiable            | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                            |
| :------------------ | :--------- | :------------- | :---------------------- | :---------------- | :-------------------- | :------------------ | :---------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | Unknown identifiability | Forbidden         | Allowed               | none                | [list-certificates-v2-output.json\*](traefik/list-certificates-v2-output.json "open original schema") |

## key Type

`string`

## key Examples

```json
"RSA 4096"
```

```json
"ECDSA P-384"
```
