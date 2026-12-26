"""Executa mutações isoladas e guarda as saídas completas dos processos Godot."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


LAB = Path("tests/experiments/calendar_engine")
ENGINE = LAB / "calendar_engine.gd"
RUNNER = LAB / "run_lab.gd"
T09 = "test_c03_oraculo_com_obrigacoes_e_atividades"
MUTATIONS = (
    ("pular_vencimento",
     '\t\tmatch kind:\n\t\t\t"conclusao":',
     '\t\tif kind == "vencimento":\n\t\t\tcursor += 1\n\t\t\tcontinue\n\t\tmatch kind:\n\t\t\t"conclusao":',
     T09, "Avanço"),
    ("passar_gate", 'reached = row["at"]', 'reached = limit',
     "test_t02_gates", "Parada exata"),
    ("duplicar_evento", '\t\tstaged.append(["evento", row["at"], row])',
     '\t\tstaged.append(["evento", row["at"], row])\n'
     '\t\tif kind == "folha":\n\t\t\tstaged.append(["evento", row["at"], row])',
     T09, "Oráculo independente: history"),
    ("alterar_prioridade", 'return KINDS[a["kind"]] < KINDS[b["kind"]]',
     'if a["kind"] in ["folha", "rivais"] and b["kind"] in ["folha", "rivais"]:\n'
     '\t\t\treturn a["kind"] == "rivais"\n\t\treturn KINDS[a["kind"]] < KINDS[b["kind"]]',
     T09, "Oráculo independente: history"),
    ("aceitar_overflow", 'var limit := Int64.add(now, duration)',
     'var limit := Result.success(maxi(now, now + duration))',
     "test_t08_restore_rollback", "Overflow de avanço"),
    ("avancar_pausado", 'if phase != "sessao" or typeof(duration) != TYPE_INT',
     'if phase not in ["sessao", "pausada"] or typeof(duration) != TYPE_INT',
     "test_t05_sessoes", "Pausa impede conclusão"),
    ("progresso_incorreto", 'return clampi(stop, row["start"], row["end"]) - row["start"]',
     'return clampi(stop, row["start"], row["end"]) - row["start"] + 1',
     T09, "Progresso individual"),
)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def run(godot, scratch, log):
    result = subprocess.run([godot, "--headless", "--path", str(scratch), "--script", str(RUNNER)],
                            capture_output=True, text=True, timeout=40)
    log.write_text(result.stdout + result.stderr, encoding="utf-8")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="novo diretório de logs")
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[3]
    original = (root / ENGINE).read_bytes()
    source = original.decode("utf-8")
    args.output.mkdir()
    with tempfile.TemporaryDirectory(prefix="lab005-mutacoes-") as tmp:
        scratch = Path(tmp) / "projeto"
        shutil.copytree(root, scratch, ignore=shutil.ignore_patterns(".git", ".godot", "evidence", "__pycache__"))
        target = scratch / ENGINE
        baseline = run(args.godot, scratch, args.output / "baseline.log")
        if baseline.returncode:
            raise RuntimeError("O controle sem mutação falhou")
        print(f"Controle aprovado; SHA-256 da fonte {digest(original)}")
        for name, before, after, test, expected in MUTATIONS:
            if source.count(before) != 1:
                raise ValueError(f"Âncora da mutação deve ser única: {name}")
            target.write_text(source.replace(before, after, 1), encoding="utf-8")
            try:
                result = run(args.godot, scratch, args.output / f"{name}.log")
                marker = re.search(rf"^FAIL test_calendar::{test} \(([1-9][0-9]*) asserções\)$",
                                   result.stdout, re.MULTILINE)
                if (result.returncode != 1 or not marker or expected not in result.stderr
                        or "SCRIPT ERROR" in result.stderr):
                    raise RuntimeError(f"Mutação não detectada pela asserção esperada: {name}")
                print(f"REJEITADA {name} | {test} | {expected}")
            finally:
                target.write_bytes(original)
        restored = run(args.godot, scratch, args.output / "restaurada.log")
        if restored.returncode or target.read_bytes() != original or (root / ENGINE).read_bytes() != original:
            raise RuntimeError("Controle após restaurar a fonte falhou")
        print(f"Fonte restaurada e controle aprovado; SHA-256 {digest(original)}")


if __name__ == "__main__":
    main()
