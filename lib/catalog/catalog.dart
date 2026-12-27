/// Modelos do catalogo fixo do Megane II (X84). Parsing puro (sem
/// dependencia de arquivo/asset) para poder ser testado com qualquer
/// texto JSON.
class VeiculoInfo {
  const VeiculoInfo({
    required this.modelo,
    required this.plataforma,
    required this.motor,
    required this.anoModelo,
    required this.pais,
  });

  factory VeiculoInfo.fromJson(Map<String, dynamic> json) => VeiculoInfo(
        modelo: json['modelo'] as String,
        plataforma: json['plataforma'] as String,
        motor: json['motor'] as String,
        anoModelo: json['anoModelo'] as String,
        pais: json['pais'] as String,
      );

  final String modelo;
  final String plataforma;
  final String motor;
  final String anoModelo;
  final String pais;
}

class CentralInfo {
  const CentralInfo({
    required this.id,
    required this.nome,
    required this.enderecoEnvio,
    required this.enderecoResposta,
    required this.enderecoFuncional,
    required this.sessaoAbertura,
    required this.fonte,
    this.observacao,
  });

  factory CentralInfo.fromJson(Map<String, dynamic> json) => CentralInfo(
        id: json['id'] as String,
        nome: json['nome'] as String,
        enderecoEnvio: json['enderecoEnvio'] as String,
        enderecoResposta: json['enderecoResposta'] as String,
        enderecoFuncional: json['enderecoFuncional'] as String,
        sessaoAbertura: json['sessaoAbertura'] as String,
        fonte: json['fonte'] as String,
        observacao: json['observacao'] as String?,
      );

  final String id;
  final String nome;
  final String enderecoEnvio;
  final String enderecoResposta;
  final String enderecoFuncional;
  final String sessaoAbertura;
  final String fonte;
  final String? observacao;
}

class CodigoDtcInfo {
  const CodigoDtcInfo({
    required this.codigo,
    required this.central,
    required this.descricao,
    required this.fonte,
    required this.confirmado,
    this.observacao,
  });

  factory CodigoDtcInfo.fromJson(Map<String, dynamic> json) => CodigoDtcInfo(
        codigo: json['codigo'] as String,
        central: json['central'] as String,
        descricao: json['descricao'] as String?,
        fonte: json['fonte'] as String?,
        confirmado: json['confirmado'] as bool,
        observacao: json['observacao'] as String?,
      );

  final String codigo;
  final String central;

  /// `null` quando o codigo nao tem descricao confirmada - a tela deve
  /// mostrar "sem descricao", nunca inventar um significado.
  final String? descricao;
  final String? fonte;
  final bool confirmado;
  final String? observacao;
}

class Catalog {
  const Catalog({required this.versao, required this.veiculo, required this.centrais, required this.codigos});

  factory Catalog.fromJson(Map<String, dynamic> json) {
    return Catalog(
      versao: json['versaoCatalogo'] as int,
      veiculo: VeiculoInfo.fromJson(json['veiculo'] as Map<String, dynamic>),
      centrais: (json['centrais'] as List)
          .map((e) => CentralInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      codigos: (json['codigos'] as List)
          .map((e) => CodigoDtcInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final int versao;
  final VeiculoInfo veiculo;
  final List<CentralInfo> centrais;
  final List<CodigoDtcInfo> codigos;

  /// Procura a descricao de um codigo (ex: `B1402`) pelo id da central
  /// (ex: `Painel`). Devolve `null` quando o codigo nao esta no catalogo -
  /// a tela deve mostrar "sem descricao" e nunca um palpite.
  CodigoDtcInfo? buscarCodigo(String codigo, {String? central}) {
    for (final c in codigos) {
      if (c.codigo == codigo && (central == null || c.central == central)) {
        return c;
      }
    }
    return null;
  }

  CentralInfo? buscarCentral(String id) {
    for (final c in centrais) {
      if (c.id == id) return c;
    }
    return null;
  }
}
